# Dentistry - Learning Journey

## Project Context
- **Developer**: Gabdyk (working on Archive project)
- **Goal**: Apply Archive architecture/practices to new domain (dentistry)
- **Key difference**: Using Vite instead of Webpack/Shakapacker
- **Tech stack**: Rails + GraphQL + React + TypeScript + Vite
- **Product plan**: see `docs/product_plan.md`

## Session 1: Project Planning & Architecture

### Core Architecture (from Archive)
- **Backend**: DDD (Domain-Driven Design) with domains/
- **Frontend**: FSD (Feature Sliced Design)
- **API**: GraphQL with codegen
- **State**: RTK Query + @normy
- **Patterns**: Dry-rb monads, services, facades
- **Testing**: RSpec (backend), Jest + Cypress (frontend)

### User Model (Decided)
```
User (authentication)
  ├── Patient (default role, can be anonymous)
  ├── Dentist (professional profile)
  └── ClinicAdmin (manages clinic)

Clinic (organization)
  └── ClinicMemberships (many-to-many with Dentist)
      └── requires confirmation from both sides
```

### MVP v1 Scope
**IN SCOPE:**
- ✅ User authentication (3 roles: patient, dentist, clinic_admin)
- ✅ Clinic profiles (CRUD)
- ✅ Dentist profiles (CRUD)
- ✅ Clinic-Dentist relationship (with dual confirmation)
- ✅ Basic search by location (city/district)
- ✅ Service/procedure listings with prices
- ✅ Simple reviews (later: on both dentist and clinic)

**OUT OF SCOPE (for now):**
- ❌ AI diagnostic chat
- ❌ Appointment booking system
- ❌ Payment processing
- ❌ Complex review verification
- ❌ Treatment planning tools

### Setup Checklist

#### Phase 1: Rails Backend Setup
- [x] rails new dentistry --database=postgresql
- [x] Add essential gems (vite_rails, graphql, dry-*, rspec, etc)
- [x] Update Ruby to 3.2.8 (created .ruby-version)
- [x] bundle install successful
- [x] Upgrade Rails 7.1 → 7.2 (removed Sprockets/assets config)
- [x] Create databases (dentistry_development, dentistry_test)
- [x] Rails server running successfully on http://localhost:3000
- [ ] Setup RSpec
- [ ] Create CLAUDE.md with project rules

#### Phase 2: GraphQL Setup
- [ ] Install graphql gem
- [ ] Setup GraphQL schema
- [ ] Configure codegen.yml (copy from Archive)
- [ ] Create base types and mutations structure

#### Phase 3: Vite + React Setup
- [x] Install vite_rails gem
- [x] Configure Vite (vite.config.ts)
- [x] Install React + TypeScript
- [x] Setup FSD folder structure
- [x] Configure path aliases (@app, @shared, etc)
- [x] Test hot reload
- [x] Setup Tailwind CSS v3
- [x] Setup Shadcn/ui components
- [x] Create HomePage with modals
- [x] Implement Modal management system

#### Phase 4: Database & Models (DDD)
- [x] Create 15 database tables with migrations
- [x] Setup ActiveStorage for file uploads
- [x] Create DDD domain structure (auth, dentists, clinics, services)
- [x] Create 12 models with associations
- [x] Setup enums for all status fields
- [x] Configure RuboCop for project
- [x] Setup Devise authentication
- [ ] Create seed data
- [ ] Test models in rails console

#### Phase 5: First Feature (Clinics CRUD)
- [ ] Database migrations (users, clinics, dentists, clinic_memberships)
- [ ] Models with validations
- [ ] Services (Clinics::Create, Clinics::Update, etc)
- [ ] GraphQL resolvers (queries + mutations)
- [ ] Frontend: entities/clinic
- [ ] Frontend: pages/ClinicList, pages/ClinicDetails
- [ ] Tests (RSpec + Jest)

### Reference Files
- Archive project: /home/gabdykalyk/archive
- Architecture rules: /home/gabdykalyk/archive/CLAUDE.md
- Frontend rules: /home/gabdykalyk/archive/app/javascript/CLAUDE.md

### Key Differences from Archive
1. **Vite instead of Webpack** - need to figure out Rails integration
2. **Simpler domain** - fewer domains than Archive
3. **No existing legacy code** - greenfield project

### Questions to Research
- [ ] Best practices for vite_rails gem
- [ ] How to structure GraphQL schema for multi-tenant (3 user types)
- [ ] PostGIS for geographic search vs simple city/district strings
- [ ] Review system: separate tables or polymorphic?

### Domain Planning (DDD)
Potential domains to create:
- **core** - User, authentication, shared models
- **clinics** - Clinic management, profiles
- **dentists** - Dentist profiles, specializations
- **reviews** - Review system (later)
- **search** - Search functionality (later)

### Notes
- Start with REST-like GraphQL (simple queries/mutations)
- Add complexity gradually (subscriptions, complex resolvers, etc)
- Follow Archive patterns strictly for consistency
- Document learnings as we go
