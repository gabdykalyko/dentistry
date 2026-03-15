# Dentistry Platform

Dental discovery platform connecting patients with dentists and clinics.

The current direction is a marketplace-style product:
- guests discover dentists and clinics
- users evaluate trust through profiles, clinics, reviews, and portfolio
- later the platform supports appointment requests
- dentists and clinics manage their presence through one shared account system

## Tech Stack

**Backend:**
- Ruby 3.2.8
- Rails 7.2.3
- PostgreSQL
- GraphQL
- Dry-rb ecosystem

**Frontend:**
- React 18.3.1
- TypeScript
- Vite 5.4

**Architecture:**
- Backend: Domain-Driven Design (DDD)
- Frontend: Feature Sliced Design (FSD)

## Current Status

Implemented now:
- user registration, login, logout
- session-aware GraphQL auth
- specialization list on the main page
- domain model foundation for dentists, clinics, services, and memberships

Planned next:
- public dentist list
- dentist public profile
- clinic public profile
- ownership flows for dentists and clinics
- appointment requests

## Planning Docs

- Product direction: `docs/product_plan.md`
- Implementation roadmap: `docs/implementation_plan.md`
- Project working rules: `CLAUDE.md`

## Prerequisites

- Ruby 3.2.8 (via rbenv or rvm)
- PostgreSQL 12+
- Node.js 18+
- Yarn or npm

## Setup

### Backend

```bash
bundle install
bin/rails db:create
bin/rails db:migrate
```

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

Backend tests are not set up yet.

### Validation

```bash
bundle exec rubocop
npx tsc --noEmit
bundle exec rails zeitwerk:check
npm run codegen
```
