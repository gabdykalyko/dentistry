# Dentistry Platform

Dental marketplace platform connecting patients with dentists and clinics.

## Tech Stack

**Backend:**
- Ruby 3.2.8
- Rails 7.2.3
- PostgreSQL
- GraphQL
- Dry-rb ecosystem

**Frontend (planned):**
- React 18
- TypeScript
- Vite

**Architecture:**
- Backend: Domain-Driven Design (DDD)
- Frontend: Feature Sliced Design (FSD)

## Prerequisites

- Ruby 3.2.8
- PostgreSQL 12+
- Node.js 18+ (for frontend)

## Setup

# Install dependencies
bundle install

# Setup database
rails db:create
rails db:migrate

# Run server
rails server## Development

Server runs on http://localhost:3000

### Testing
bundle exec rspec  # (when configured)### Linting
bundle exec rubocop## Project Status

🚧 In active development - Phase 1: Backend setup complete