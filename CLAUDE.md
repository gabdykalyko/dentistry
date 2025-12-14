# Dentistry Platform - Development Guidelines

## Project Overview

Dental marketplace platform connecting patients with dentists and clinics.

**Tech Stack:**
- Backend: Rails 7.2 + PostgreSQL + GraphQL
- Frontend: React 18 + TypeScript + Vite
- Architecture: DDD (backend) + FSD (frontend)

---

## Backend Guidelines

### Domain Structure

```
app/domains/
├── auth/       - Authentication (User)
├── dentists/   - Dentist profiles, specializations, cases
└── clinics/    - Clinics, branches, services, prices
```

### Critical Rules

**Models (`app/domains/*/models/*.rb`):**
- Use `frozen_string_literal: true`
- Use enums instead of strings for status fields
- Add validations for all required fields
- Use `dependent: :destroy` or `:nullify` for associations

**GraphQL (`app/domains/*/gql/*.rb`):**
- Organize types by domain
- Use proper modules (Auth::UserType, Dentists::DentistProfileType)
- Add descriptions to fields

### Commands

```bash
# Run migrations
rails db:migrate

# Rollback
rails db:rollback

# Reset database (development only!)
rails db:drop db:create db:migrate db:seed

# Linting
bundle exec rubocop
bundle exec rubocop -A  # Auto-fix

# Console
rails console
```

---

## Frontend Guidelines

### FSD Structure

```
app/javascript/
├── app/          - App-wide providers, routing
├── pages/        - Page components
├── widgets/      - Composite UI blocks
├── features/     - User interactions (future)
├── entities/     - Business entities (future)
├── shared/       - Reusable code
│   ├── ui/       - UI components (Button, Input, Dialog)
│   └── lib/      - Utilities
└── entrypoints/  - Vite entry points
```

### Critical Rules

**Components:**
- Keep under 50 lines
- Use `React.FC` for type safety
- Use `React.memo` for shared/widgets/entities
- Use `useCallback` for function props

**Imports:**
- Use path aliases: `@app`, `@pages`, `@widgets`, `@shared`
- No relative imports like `../../../`

**Styling:**
- Use Tailwind classes
- Use Shadcn/ui components
- No inline styles

### Commands

```bash
# Start Vite dev server
bin/vite dev

# Start Rails server
rails s

# Open app
http://localhost:3000
```

---

## Architecture Patterns

### DDD (Backend)

**Domain boundaries:**
- Each domain is independent
- No direct cross-domain model associations
- Use services for business logic (future)

### FSD (Frontend)

**Layer rules:**
- app → pages → widgets → features → entities → shared
- Lower layers can't import from higher layers
- Use providers for cross-component communication

---

## Database

**Tables:** 15 tables with UUID primary keys

**Key relationships:**
- User ←→ DentistProfile (one-to-one)
- User ←→ Clinic (many-to-many via clinic_admins)
- DentistProfile ←→ Clinic (many-to-many via clinic_memberships)
- DentistProfile ←→ Specialization (many-to-many)
- Clinic ←→ Service (many-to-many via clinic_services)

**File uploads:** ActiveStorage (avatars, logos, certificates, photos)

---

## Development Workflow

1. Create migration
2. Run migration
3. Create/update model
4. Add GraphQL type (if needed)
5. Test in console
6. Run RuboCop
7. Commit

---

## Project Status

✅ Phase 1: Rails backend setup  
✅ Phase 2: Vite + React + TypeScript  
✅ Phase 3: UI with Tailwind + Shadcn  
✅ Phase 4: Database + Models + Devise  
✅ Phase 5: GraphQL setup  
🚧 Phase 6: Connect frontend to backend (in progress)

