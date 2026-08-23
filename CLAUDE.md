# Dentistry Project Guidelines

## What This Project Is

Dentistry is a dental discovery platform.

Primary product goal:
- help guests find dentists and clinics
- show enough trust signals to choose a provider
- later support appointment requests
- let dentists and clinics manage their presence through one shared account system

Reference direction:
- similar to `doq.kz` in marketplace/discovery behavior
- not a full copy

Planning docs:
- `docs/product_plan.md`
- `docs/implementation_plan.md`
- `docs/learning_notes.md`

## Current Stage

Already implemented:
- Rails + GraphQL + React/Vite foundation
- authentication via GraphQL
- `currentUser`
- specialization list on the main page
- domain model foundation for dentists, clinics, services, and memberships

Current priority:
1. public dentist discovery
2. dentist public profile
3. clinic public profile
4. ownership flows
5. appointment requests

## Product Rules

### Marketplace First

Do not over-focus on private cabinet/admin features before public discovery works well.

The MVP value is:
- a guest can search dentists
- open a dentist profile
- understand where the dentist works
- build trust from profile/clinic/reviews/portfolio

### One Account System

Use one `User` for authentication and identity.

Attach capabilities/entities to that user:
- `DentistProfile`
- `ClinicAdmin`
- clinic ownership/management relationships

Do not introduce separate login systems for patients, dentists, and clinics.

### Appointments

Do not build full scheduling first.

Start with appointment requests:
- patient chooses dentist/clinic/time
- request is submitted
- clinic/dentist confirms or rejects later

### Search

Keep MVP search simple:
- city
- specialization
- clinic

Do not start with complex geospatial or map-first infrastructure.

## Backend Rules

## Domain Structure

Current domains:
- `auth`
- `dentists`
- `clinics`

Later domains when needed:
- `appointments`
- `reviews`
- `search`

Use domain folders under `app/domains` for GraphQL types/resolvers/mutations
and for domain services.

Models are deliberately **not** in domain folders — see below.

### Models

Models live in:
- `app/models` (flat)

Rationale: the models were briefly kept in `app/domains/*/models` with a
custom Zeitwerk `collapse` initializer so they would still resolve as
top-level constants (`User`, not `Auth::Models::User`). That cost ~30 lines
of autoload plumbing and gave nothing back at this size, and the newest
model (`Appointment`) had already drifted into `app/models` anyway. Domain
folders solve a coordination problem between many engineers; this project
does not have one. Keep models flat until it actually hurts.

Rules:
- prefer UUID-backed entities
- use enums for statuses
- add validations for public-facing required data
- use explicit association dependencies
- keep public/professional data on domain entities, not on `User` unless it is truly identity/auth data

Examples:
- dentist public information belongs on `DentistProfile`
- clinic public information belongs on `Clinic`
- auth/session behavior belongs on `User`

### Business Logic

As complexity grows:
- keep models relatively lean
- move multi-step business rules into domain services
- avoid fat GraphQL mutations containing all business logic

Good candidates for service objects later:
- clinic invitation flow
- dentist join request flow
- appointment request creation
- profile moderation/approval

## GraphQL Rules

### Schema Strategy

Use one schema for now.

Do not create separate public/private schemas unless the app truly outgrows one schema.

Instead:
- keep public queries explicit
- keep session-aware queries explicit
- guard private queries/mutations with auth helpers

### Auth Rules

Shared auth helpers exist in:
- `app/graphql/graphql_authentication.rb`

Use them from base resolver/mutation classes.

Do not reach into `context[:current_user]` or `context[:sign_in]` directly in every resolver unless there is a strong reason.

Prefer:
- `current_user`
- `authenticated?`
- `require_current_user!`
- `sign_in_user!`
- `sign_out_current_user!`

### Root API Organization

Keep root types readable and grouped.

Use sections like:
- Relay support
- public catalog fields
- session-aware fields
- private/account fields

Do not let `QueryType` and `MutationType` become random long lists.

### Queries and Mutations

Prefer domain namespacing for types/resolvers/mutations:
- `Auth::GQL::Users::*`
- `Dentists::GQL::*`
- `Clinics::GQL::*`

When adding private operations:
- enforce auth
- keep permission checks explicit
- prefer clear GraphQL errors over silent `nil` behavior for forbidden actions

### Error Handling

Use structured GraphQL errors or typed mutation errors consistently.

Current pattern:
- auth/register/login mutations return typed error payloads

That is fine to continue where it helps UX.

## Frontend Rules

### Structure

Follow FSD direction, but keep it practical.

Current layers:
- `app`
- `pages`
- `widgets`
- `shared`

Add `features` and `entities` only when there is enough complexity to justify them.

Do not create empty architectural layers just to look “correct”.

### API Layer

GraphQL documents live under:
- `app/javascript/shared/api/*.graphql`

Generated types live under:
- `app/javascript/shared/api/generated/types.ts`

Rules:
- edit GraphQL documents, not generated files
- regenerate types after schema/query changes

### UI Direction

The UI should support a marketplace product:
- search
- cards/lists
- profiles
- trust signals

Do not spend too much time polishing internal cabinet UI before public pages exist.

## Current Recommended Build Order

### Milestone 1
- dentist public list query
- dentist list page
- specialization/city filters

### Milestone 2
- dentist public profile query
- dentist profile page

### Milestone 3
- clinic public profile query
- clinic profile page

### Milestone 4
- create/edit dentist profile
- create/edit clinic
- membership invitation/request flows

### Milestone 5
- appointment requests

## Testing and Validation

Current validation commands:

```bash
bundle exec rubocop
npx tsc --noEmit
bundle exec rails zeitwerk:check
npm run codegen
```

When adding important behavior:
- prefer request/schema tests for GraphQL
- add tests around auth and permissions first

High-priority future tests:
- register/login/logout flows
- unauthenticated access to private mutations
- dentist search query
- dentist profile query
- clinic membership permissions

## Things To Avoid

- copying a large team's architecture wholesale: patterns that pay for
  themselves across many engineers (deep domain folders, monad/validation
  layers, observability plumbing) are pure overhead for one developer.
  Copy the habits — structured error codes, invariants in model
  validations, request tests at the API boundary — not the structure.
  If a pattern needs a workaround to keep working, it is not paying rent.
- adding gems before there is code that uses them
- full public/private schema split too early
- full scheduling engine too early
- overly abstract DDD services before business logic exists
- treating `User` as the dentist public entity
- building large admin/backoffice surfaces before public marketplace features

## Useful Commands

```bash
bin/rails server
bin/vite dev
bundle exec rubocop
npx tsc --noEmit
bundle exec rails zeitwerk:check
npm run codegen
```
