# Dentistry Platform

Dental discovery platform connecting patients with dentists and clinics.

The current direction is a marketplace-style product:
- guests discover dentists and clinics
- users evaluate trust through profiles, clinics, reviews, and portfolio
- authenticated patients can submit appointment requests
- dentists and clinics manage their presence through one shared account system

## Tech Stack

**Backend:**
- Ruby 3.3.11
- Rails 8.1
- PostgreSQL
- GraphQL (graphql-ruby)
- Devise + devise-jwt

**Frontend:**
- React 19
- TypeScript 7
- Vite 7
- Tailwind CSS
- RTK Query + graphql-codegen

**Architecture:**
- Backend: models flat in `app/models`, GraphQL grouped by domain under
  `app/domains/*/gql`, domain services under `app/domains/*/services`
- Frontend: Feature Sliced Design, only the layers that are actually used
  (`app`, `pages`, `widgets`, `shared`)

## Current Status

The V1 marketplace loop described in `docs/product_plan.md` is built.

Implemented:
- registration, login, logout — cookie session for the web client, Bearer
  token (JWT) for API clients
- home page search: one field, in the city already chosen
- dentist search by query, specialization, clinic, district and date, where the
  query also matches procedure names
- clinics list, procedures directory, dentist and clinic profile pages
- dentist and clinic ownership, dentist-clinic invitation/request/confirmation
- moderation and an admin panel for every model, in Avo at /admin
- appointment requests, including requests from people with no account, behind
  phone verification
- appointment inbox for dentists and clinic admins, with status transitions;
  patients can cancel their own visit
- booking a specific free half hour from the dentist's published hours at that
  clinic, falling back to asking for a time when a clinic publishes none
- reviews and ratings, earned by a completed visit
- price of a visit per dentist per clinic; sorting by price, rating, experience
- district filter, clinic opening hours, and an "open now" filter
- one-time phone codes, rate limited per phone and per IP, delivered from a
  background job so a slow provider cannot slow down a booking
- booking straight from the listing: free half hours on the card, a dialog for
  the name and the phone, and a patient account created from that phone — no
  registration step anywhere in the path
- signing in with an SMS code (patients) or a password (dentists and clinics);
  registration proves the phone with a code too, so no account exists on a
  number nobody answered
- the clinic is told about a new request, and the patient about the answer,
  by SMS from a background job
- one live appointment per dentist, clinic and half hour, guaranteed by a
  partial unique index rather than by a check that can race
- password reset by SMS code
- one city, chosen once in the header and remembered, rather than a filter
  repeated on every page; filters behind a single control
- the whole interface in Russian and Kazakh, Kazakh under /kk, with hreflang
- portfolio cases on dentist profiles, moderated
- every public page rendered by Rails as HTML, with real addresses,
  server-computed metadata, a sitemap and pagination; React is left with the
  account area and five islands, and the API client is loaded only when someone
  opens something that talks to it
- error tracking wired behind `SENTRY_DSN`, silent without one

Planned next:
- deploy: nothing runs anywhere yet, which is what the rendering work is
  waiting on. Decided: PS Cloud in Kazakhstan with Coolify, shared with `duel`,
  on `dentistry.kz`. See `docs/deployment.md`
- an SMS provider inside `Auth::Services::SmsDeliverer`; it raises in
  production on purpose, so guest booking needs one before launch. The job, the
  retries and the failure path around it are already in place.
- photos: dentist portraits, clinic pictures and portfolio before/afters. The
  catalogue is text on every card today, which is a hard way to sell a dentist.
  Needs the bucket, so it rides with the deploy.
- an interactive map, and "near me" — the reference has both and this does not
- the mobile app (Expo, `mobile/`): the professional inbox is in; push
  notifications and the patient side are next. See `mobile/README.md`

## Planning Docs

- Product direction: `docs/product_plan.md`
- Implementation roadmap: `docs/implementation_plan.md`
- Market research, what to take from other platforms: `docs/market_research.md`
- Product, UX, security and launch-readiness audit: [`docs/audit-2026-08-30.md`](docs/audit-2026-08-30.md)
  (taken at `ffeb7c0`; its own status block says what has been closed since)
- Why things are the way they are: `docs/decisions.md`
- Project working rules: `CLAUDE.md` (path-specific ones in `.claude/rules/`)

## Prerequisites

- Ruby 3.3.11 (mise, rbenv or rvm)
- PostgreSQL 12+
- Node.js 24 (`.nvmrc`; `nvm use` picks it up). Node 20 reached end of life on 2026-04-30, and Expo SDK 58 needs 22.13+
- npm (the lockfile is `package-lock.json`)
- libvips, for case photos (`sudo apt install libvips42t64` on Ubuntu 24.04,
  `brew install vips` on macOS); the production image already has it

## Setup

### Backend

```bash
bundle install
bin/rails db:setup   # create, load schema, seed
```

If PostgreSQL does not listen on the default port, point the app at it with a
local `.env` (dotenv is already loaded): `PGPORT=5433`.

### Frontend

```bash
npm install
```

### Running the application

You need to run **two processes**:

Terminal 1:

```bash
bin/vite dev
```

Terminal 2:

```bash
bin/rails server
```

Then open `http://localhost:3000`.

Background jobs run inline in development, so there is no worker to start. In
production they run on Solid Queue and need a third process, `bin/jobs` — see
`docs/deployment.md`.

### Hot Module Replacement (HMR)

Vite provides instant hot reload for React components. Changes appear in milliseconds without losing component state.

### Testing

Every check CI runs, in one command (`config/ci.rb` lists them):

```bash
bin/ci
```

It covers RuboCop, the design-token ratchet, Zeitwerk, gem and npm audits,
Brakeman, RSpec, TypeScript, GraphQL codegen drift and a production asset
build. One spec: `bundle exec rspec spec/path_spec.rb`.

Phone verification writes the code to the log instead of sending an SMS in
development, so the guest booking and password reset flows are usable locally
end to end.

### Validation

`bin/ci`, as above. After a schema or `.graphql` change, `npm run codegen` first.
