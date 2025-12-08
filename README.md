# Dentistry Platform

Dental marketplace platform connecting patients with dentists and clinics.

## Tech Stack

**Backend:**
- Ruby 3.2.8
- Rails 7.2.3
- PostgreSQL
- GraphQL (planned)
- Dry-rb ecosystem

**Frontend:**
- React 18.3.1
- TypeScript
- Vite 5.4

**Architecture:**
- Backend: Domain-Driven Design (DDD)
- Frontend: Feature Sliced Design (FSD)

## Prerequisites

- Ruby 3.2.8 (via rbenv or rvm)
- PostgreSQL 12+
- Node.js 18+
- Yarn or npm

## Setup

### Backend

# Install Ruby dependencies
bundle install

# Setup database
rails db:create
rails db:migrate### Frontend

# Install Node dependencies
npm install
# or
yarn install## Development

### Running the application

You need to run **two processes**:

**Terminal 1 - Vite dev server (frontend):**
bin/vite dev**Terminal 2 - Rails server (backend):**
rails serverThen open http://localhost:3000

### Hot Module Replacement (HMR)

Vite provides instant hot reload for React components. Changes appear in milliseconds without losing component state.

### Testing

# Backend tests (when configured)
bundle exec rspec

# Frontend tests (when configured)
npm test### Linting

# Backend
bundle exec rubocop

# Frontend (when configured)
npm run lint## Project Structure