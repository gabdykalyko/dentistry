# syntax=docker/dockerfile:1
# Build with: docker build -t dentistry .
# Run with:   docker run --rm -p 3000:3000 -e SECRET_KEY_BASE=... -e DATABASE_URL=... dentistry
#
# Solid Queue runs inside Puma when SOLID_QUEUE_IN_PUMA is set (config/puma.rb).
# A separate worker is still this image with `./bin/jobs`; it does not run
# db:prepare (bin/docker-entrypoint), only the web process migrates.

ARG RUBY_VERSION=3.3.14
FROM registry.docker.com/library/ruby:$RUBY_VERSION-slim AS base

WORKDIR /rails

ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test"

# --- the app's web build ------------------------------------------------------
# The Expo app (mobile/) exported for the browser, served by Rails under /app
# (ADR 0001, bin/build-app-web). Static files only: no Node in the final image.
FROM node:24-slim AS app-web

WORKDIR /mobile
COPY mobile/package.json mobile/package-lock.json ./
RUN npm ci
COPY mobile/ ./
RUN npx expo export --platform web --output-dir /app-web

# --- build stage -------------------------------------------------------------
FROM base AS build

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libvips pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Node is needed at build time only: assets:precompile invokes vite:build, which
# bundles the frontend. Copied from the official image rather than compiled, and
# pinned to the same major as .nvmrc, which the developer machine and CI use.
COPY --from=node:24-slim /usr/local/bin/node /usr/local/bin/node
COPY --from=node:24-slim /usr/local/lib/node_modules /usr/local/lib/node_modules
# vite_ruby runs the bundler through npx, so both launchers are needed.
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && \
    ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile --gemfile

COPY package.json package-lock.json .npmrc ./
RUN npm ci

COPY . .

RUN bundle exec bootsnap precompile app/ lib/

# Builds both the Vite bundle (via vite_rails) and the Propshaft assets Avo ships.
RUN SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile && \
    rm -rf node_modules

# The app's web build: scripts and assets into public/app, its page where
# AppShellController reads it. The app's sources stay out of the image.
COPY --from=app-web /app-web /tmp/app-web
RUN bin/build-app-web /tmp/app-web && rm -rf /tmp/app-web mobile

# --- runtime stage -----------------------------------------------------------
FROM base

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 libvips postgresql-client && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives && \
    ln -s /usr/lib/$(uname -m)-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so

# jemalloc and two malloc arenas keep a threaded Ruby process from slowly
# growing through fragmentation; the server's memory is shared by every app.
ENV LD_PRELOAD="/usr/local/lib/libjemalloc.so" \
    MALLOC_ARENA_MAX="2"

COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /rails /rails

RUN useradd rails --create-home --shell /bin/bash && \
    chown -R rails:rails db log storage tmp
USER rails:rails

# The commit this image was built from, for Sentry's releases. Coolify passes it
# as a build argument. Last, so a new commit does not invalidate the layers
# above.
ARG SOURCE_COMMIT=""
ENV SOURCE_COMMIT=$SOURCE_COMMIT

ENTRYPOINT ["/rails/bin/docker-entrypoint"]

EXPOSE 3000
CMD ["./bin/rails", "server"]
