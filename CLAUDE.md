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

The V1 marketplace loop is built and the public pages are server-rendered.
Search on query + city, dentist/clinic/procedure discovery with real addresses
and pagination, both profile types, ownership and membership flows, guest
appointment requests behind a one-time phone code, and a professional
appointment inbox. Moderation and admin live in Avo at /admin. Auth works with
a cookie session for the web client and a Bearer token for API clients.

Rendering rule, settled: a page a stranger has to find through search is served
as HTML by the server; a page behind a login is rendered by the client. React is
down to the account area and four islands.

Since then: reviews with ratings, the price of a visit with sorting, a time
picked from the dentist's published hours, a district filter and clinic opening
hours.

See `README.md` for the current implemented/planned split, and
`docs/implementation_plan.md` for what is left.

Current priority:
1. deploy — nothing runs anywhere, so the rendering and URL work earns nothing
   yet, and the operational debt (secrets, backups, error tracking) keeps
   accumulating unseen. See `docs/deployment.md`.
2. an SMS provider behind `Auth::Services::SmsDeliverer`, moved into a
   background job
3. password reset by SMS code; the Devise email flow is enabled but broken
4. where dentists and clinics actually come from — no planning doc covers the
   supply side
5. portfolio/cases on dentist profiles (photos need a bucket first)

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

Do not build full scheduling first. Requests, not calendars.

How it works now:
- patient or guest chooses dentist/clinic/time and submits a request
- a guest must confirm their phone with a one-time code first; the
  confirmation is good for 30 minutes and is consumed by the request
- the dentist and the clinic admins see it in their inbox and move it through
  `pending -> confirmed/rejected/cancelled -> completed`
- transitions are whitelisted in `UpdateStatusMutation`, not free-form updates,
  and permissions are computed per actor: a manager gets the full table, the
  patient gets `cancelled` and nothing else
- when the dentist publishes hours for that clinic, the patient picks a free
  half hour from `Appointments::Services::SlotFinder`; a membership with no
  schedule falls back to a free-form time, so a clinic we have not onboarded
  properly never becomes unbookable
- the model validates the time too, not just the form: it can arrive from a
  stale page or straight from the API
- requests are capped per phone and per patient (see `Appointment`)

### Search

Keep search simple. `DentistProfile.search` matches dentist name,
specialization, clinic name and procedure (service name and category) with
ILIKE, and the resolver filters by city, clinic and specialization.

Do not start with complex geospatial or map-first infrastructure, and do not
reach for a search engine before ILIKE actually stops being enough.

Missing and worth doing before real data volume: pagination. Every list
resolver returns the full result set today.

## Backend Rules

## Domain Structure

Current domains:
- `auth` — users, sessions, API tokens, phone verification
- `dentists`
- `clinics`
- `appointments`

Later domains when needed:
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

### Time

The app runs in `Asia/Almaty` and stores timestamps as UTC.

`:time` is deliberately **out** of `time_zone_aware_types`: schedule and opening
hour columns are wall-clock — nine in the morning where the clinic stands, not
an instant — and letting Rails convert them turned a 00:00–23:30 day into
19:00–18:30. Do not put it back.

### Reviews

A review is earned by a completed appointment: the appointment is both the
entitlement and the proof. Reviews publish immediately, and moderation exists to
take abuse down rather than to let honest ones through. One review per visit,
for the dentist or the clinic.

### Cached figures

Ratings (`rating_average`, `reviews_count`) and the cheapest visit price
(`consultation_price_from`) are cached on the record so a list page can show and
sort by them without an aggregate join per row. They are recomputed with
`update_column` from the writing model's callback — validations there would
recurse.

### Money

Prices go through the `money` helper. Rails' default delimiter is a comma and
the price columns are decimals, so a raw `number_with_delimiter` renders
"150 000.0" with a comma.

## GraphQL Rules

### Schema Strategy

Use one schema for now.

Do not create separate public/private schemas unless the app truly outgrows one schema.

Instead:
- keep public queries explicit
- keep session-aware queries explicit
- guard private queries/mutations with auth helpers

### Auth Rules

Two ways in, one identity: the web client rides a Devise cookie session, API
clients send `Authorization: Bearer <jwt>`. `loginUser` and `registerUser`
return a token; `Auth::Services::AccessTokens` issues and revokes it, because
devise-jwt's path-based dispatch is meaningless when everything is one
`POST /graphql`. `GraphqlController` skips CSRF only for Bearer requests.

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

## Build Order

Milestones 1-5 of the original build order (dentist list, dentist profile,
clinic profile, ownership and membership flows, appointment requests) are
done, along with guest booking and the professional inbox. The remaining work
is listed under Current Stage above and in `docs/implementation_plan.md`.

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
