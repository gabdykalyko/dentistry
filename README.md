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
- home page search on query + city
- dentist search by query, city, specialization and clinic, where the query
  also matches procedure names
- clinics list, procedures directory, dentist and clinic profile pages
- dentist and clinic ownership, dentist-clinic invitation/request/confirmation
- moderation for dentist profiles and clinics
- appointment requests, including guest requests behind phone verification
- appointment inbox for dentists and clinic admins, with status transitions
- one-time phone codes, rate limited per phone and per IP

Planned next:
- decide how discovery pages get rendered for search engines: everything is
  client-rendered off a single `pages#home` action today, with one global
  `<title>`, so profiles and listings are invisible to crawlers
- reviews, and portfolio/cases on dentist profiles
- pagination — every list resolver currently returns the full result set
- an SMS provider behind `Auth::Services::SmsDeliverer`; nothing is wired up,
  so codes only reach the log
- a mobile client (Expo); the token auth it needs is in place
- CI

## Planning Docs

- Product direction: `docs/product_plan.md`
- Implementation roadmap: `docs/implementation_plan.md`
- Project working rules: `CLAUDE.md`

## Prerequisites

- Ruby 3.3.11 (mise, rbenv or rvm)
- PostgreSQL 12+
- Node.js 20.19+
- npm (the lockfile is `package-lock.json`)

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

### Hot Module Replacement (HMR)

Vite provides instant hot reload for React components. Changes appear in milliseconds without losing component state.

### Testing

Automated checks currently used:

```bash
bundle exec rspec
bundle exec rubocop
```

Phone verification writes the code to the log instead of sending an SMS in
development, so the guest booking flow is usable locally end to end.

### Validation

```bash
bundle exec rubocop
npx tsc --noEmit
bundle exec rails zeitwerk:check
npm run codegen
```
