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
- `docs/market_research.md` — doq.kz, iDoctor, 103.kz, 2GIS and Russian and
  Western platforms, and what to take from them (in Russian)
- `docs/audit-2026-08-30.md` — an outside audit of product, UX, security and
  launch readiness. Read its status block first: it was taken before the
  patient-first pass and several of its findings are closed.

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
picked from the dentist's published hours, a district filter, clinic opening
hours, and a dentist portfolio.

Then the work that needed no host: background jobs on Solid Queue with the SMS
send moved off the request, password reset by SMS code (Devise's `:recoverable`
is gone), error tracking behind `SENTRY_DSN`, query cost limits on the public
GraphQL endpoint, and the API client off the critical path of every public page.

Then the patient-first pass: the site was following its reference too closely,
so the visual language was rebuilt around it (see Design below), the city became
a decision made once in the header rather than a filter on every page, free
times moved onto the listing card with a booking dialog behind them, the filters
went behind one control, the interface became bilingual, and booking without an
account now creates a patient from the phone number instead of a guest row.

See `README.md` for the current implemented/planned split, and
`docs/implementation_plan.md` for what is left.

Current priority:
0. photos — the catalogue is text on every card, and a dental marketplace is
   judged on faces and before/afters. Needs the bucket, so it rides with deploy.
1. deploy — nothing runs anywhere, so the rendering and URL work earns nothing
   yet, and what is left of the operational debt (secrets, backups, uptime)
   keeps accumulating unseen. See `docs/deployment.md`.
2. an SMS provider inside `Auth::Services::SmsDeliverer`. The job, the retries
   and the failure path are in place; the provider is the only thing missing,
   and guest booking cannot go live without it.
3. where dentists and clinics actually come from — no planning doc covers the
   supply side
4. photos on portfolio cases and certificates (they need a bucket first; the
   text side has shipped)

## Design

The reference (`doq.kz`) is a blue portal: a coloured bar across the top with
the search in it, tinted panels, saturated accents. Copying its interaction
patterns is fine and expected — slots on a card, filters behind one button, a
booking dialog are what this kind of product is. Copying its *look* is not.

The direction is warm minimalism, and it is deliberately the opposite of the
reference on every axis:

- an off-white paper ground (`bg-canvas`), never a coloured header bar
- warm greys, not blue-greys; one restrained pine accent and nothing else
- borders instead of shadows, small radii, no gradients
- type carries the page: large tight headings, generous space

Colours live as named tokens in `app/javascript/app/index.css` — `canvas`,
`surface`, `sand`, `line`, `ink`, `ink-soft`, `ink-faint`, `pine`. Use those,
not Tailwind's palette: a `text-slate-500` anywhere is the old design leaking
back. The shadcn HSL variables are tuned to the same palette so an island
cannot drift away from the page it sits in.

## Product Rules

### Marketplace First

Do not over-focus on private cabinet/admin features before public discovery works well.

The MVP value is:
- a guest can search dentists
- open a dentist profile
- understand where the dentist works
- build trust from profile/clinic/reviews/portfolio

### One Account System

Use one `User` for authentication and identity — including patients who never
registered. Booking with a proved phone number and a name creates the account:
that is what later lets someone sign in, see their visits and review the
appointment, none of which a nameless guest row could ever do. Email is optional
(the column is nullable) and a patient account has a password nobody has seen.

Every account starts with a phone somebody answered: registration asks for a
one-time code, booking creates its patients from one, and signing in with a code
is itself a proof. That is what lets booking trust a signed-in patient without
asking again — do not weaken it without changing that check too.

Two ways in:
- **phone code** — the default in the dialog, and the only way for a patient
  the site created from a booking
- **password** — kept for dentists and clinic staff, who sign in often

Attach capabilities/entities to that user:
- `DentistProfile`
- `ClinicAdmin`
- clinic ownership/management relationships

Do not introduce separate login systems for patients, dentists, and clinics.

### Appointments

Do not build full scheduling first. Requests, not calendars.

How it works now:
- the patient picks a dentist, a clinic and a time and submits a request
- someone without an account confirms the phone with a one-time code first; the
  confirmation is good for 30 minutes and is consumed by the request, which
  also creates their patient account
- the dentist and the clinic admins see it in their inbox and move it through
  `pending -> confirmed/rejected/cancelled -> completed`
- transitions are whitelisted in `UpdateStatusMutation`, not free-form updates,
  and permissions are computed per actor: a manager gets the full table, the
  patient gets `cancelled` and nothing else
- free half hours are on the listing card itself, not behind a click into the
  profile: found the dentist, picked the time, filled in a name and a phone,
  done. `Appointments::Services::SlotFinder` answers for one dentist;
  `SlotBoard` answers for a whole page in a fixed two queries, and a listing
  must use the second — the first asks the database once per dentist per day
- a slot is a plain link to the profile with the time in the address, which the
  booking island intercepts. Without JavaScript the link still works
- a membership with no schedule falls back to a free-form time, so a clinic we
  have not onboarded properly never becomes unbookable
- the model validates the time too, not just the form: it can arrive from a
  stale page or straight from the API
- and the database guarantees it: a partial unique index allows one live
  appointment per dentist, clinic and half hour. The availability check is for a
  friendly error; the index is what makes double booking impossible, because a
  check followed by an insert is a race
- both sides are told. A new request texts the clinic, an answer texts the
  patient, through `AppointmentNotificationJob` — a request that reaches the
  database and nobody's phone has connected nobody
- requests are capped by how the person is authenticated, not by whether a row
  exists: signed in, the patient cap; otherwise the phone cap, which counts
  across `patient_id` and `guest_phone` so creating an account from a booking
  cannot be used to buy a bigger allowance (see `Appointment`)

### The City

One decision, made once, in the header — not a filter repeated on every listing.
It is remembered in a cookie, and every listing lives at a city address
(`/dentists/almaty`). A listing asked for without a city redirects to the city
being browsed; a city nobody practises in is a 404, never a fallback to another
city under a canonical URL that names the wrong one.

The product launches in Almaty. Nothing is hard-coded to one city — the picker
simply has one entry until there are more.

### Two Languages

Russian at the bare path, Kazakh under `/kk`, so every URL already published and
indexed is untouched. `hreflang` in the layout links the pair.

- no string in a view: everything goes through `t()`, and `spec/i18n_spec.rb`
  fails the build when a key is missing from either language
- `I18n.available_locales` also carries `:en` for the Avo staff panel;
  `ApplicationController::PUBLIC_LOCALES` is the pair the site actually offers
- **path helpers must be called with named arguments** — `dentist_path(id: x)`,
  never `dentist_path(x)`. `(:locale)` is the first dynamic segment of every
  public route, so a positional argument lands in it and the helper raises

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

### Background Jobs

Solid Queue, on the application's own database rather than a second one — a
managed Postgres to hold a job table that sees a few rows an hour is not worth
paying for at this size. The tables come from an ordinary migration, so they are
in `db/schema.rb` with everything else.

- production runs the queue and needs the worker process (`bin/jobs`) alongside
  the web one
- development runs `:inline`. A third process next to the server and vite is
  friction, and a phone code sitting in a queue nobody drains would silently
  break the local booking flow. Inline still serialises the job, so arguments
  that cannot round-trip fail here rather than in production.
- test runs `:test`: assert what was enqueued, run it with `perform_enqueued_jobs`

Finished jobs are deleted rather than kept (`preserve_finished_jobs = false`),
because the one job there is carries a one-time code in its arguments.

Put work in a job when a request should not wait for it or when it talks to
somebody else's server. Do not add a job to look asynchronous.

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

`/graphql` is public, so the cost of a query is bounded before it runs:
`max_depth`, `max_complexity` and `max_query_string_tokens` are set on
`DentistrySchema`. The limits sit well above what the app's own documents need —
if a legitimate new query trips one, raise the limit deliberately and say why.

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
