# frozen_string_literal: true

source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.3.14'

# === Gems in alphabetical order ===
# After adding a gem, run sort the gems in alphabetical order:
# gem exec ordinare

gem 'avo', '~> 4.5'
gem 'aws-sdk-s3', require: false # ActiveStorage on any S3-compatible bucket
gem 'bootsnap', '>= 1.16.0', require: false # Reduces boot times through caching; required in config/boot.rb
gem 'devise', '~> 5.0'
gem 'devise-jwt', '~> 0.13'
gem 'graphql', '~> 2.6'
gem 'image_processing', '~> 2.3' # libvips: strip photo metadata, resize case photos
gem 'pg', '>= 0.18', '< 2.0'
gem 'propshaft' # Avo ships its own assets and needs a pipeline to serve them
gem 'puma', '~> 8.0'
gem 'rails', '~> 8.1'
# Russian and Kazakh plural rules, month names and Active Record error
# messages. Hand-rolling "1 врач / 2 врача / 5 врачей" is a known way to get
# it wrong, and without this every model error renders in English.
gem 'rails-i18n', '~> 8.1'
# The libvips binding behind image_processing, which stopped depending on it in
# 2.0: without it every photo variant fails with LoadError.
gem 'ruby-vips', '~> 2.2'
gem 'sentry-rails', '~> 7.3' # No-op without SENTRY_DSN; see config/initializers/sentry.rb
gem 'solid_queue', '~> 1.7'
# Stops a migration that would lock a busy table or break the running code
# during a deploy (removing a column the old code still reads, an index built
# without CONCURRENTLY) and says how to do it safely. See docs/runbooks.md.
gem 'strong_migrations', '~> 2.8'
# Turbo Drive, Frames and Streams for the site, public and signed in (ADR 0002).
# Avo already brought it in; now the site uses it too.
gem 'turbo-rails', '~> 2.0'
gem 'vite_rails', '~> 3.11'

group :development, :test do
  gem 'brakeman', require: false
  gem 'bundler-audit', require: false
  gem 'dotenv-rails'
  gem 'pry-byebug', '~> 3.12'
  gem 'pry-rails', '~> 0.3.9'
  gem 'rspec-rails', '~> 8.1'
  gem 'rubocop', '~> 1.93', require: false
  gem 'rubocop-rails', '~> 2.38', require: false
  gem 'rubocop-rspec', '~> 3.11', require: false
end

group :development do
  gem 'graphiql-rails'
  gem 'web-console'
end

group :test do
  gem 'shoulda-matchers', '~> 8.0'
end
