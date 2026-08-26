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

## Session 2 (2026-08-23): Cleanup, Upgrade, Auth

The project sat untouched from mid-April to late August. Picking it back up
produced more lessons about judgement than about code.

### Copying Archive was the wrong instinct

Session 1 above says "Follow Archive patterns strictly for consistency". That
turned out to be the main source of friction, and it has been undone:

- four dry-rb gems sat in the Gemfile with zero `Dry::` usages in the codebase
- the models lived in `app/domains/*/models` behind a custom Zeitwerk
  `collapse` initializer and a hand-rolled directory-globbing helper, about 30
  lines of plumbing whose only job was to let `User` still be called `User`
- 55 files under `app/domains` supported exactly one domain service
- `query_log_tags` with GraphQL instrumentation was copied over, with no APM
  to send it to
- meanwhile the parts of Archive that actually matter — tests, CI — were not
  copied at all: three spec files and no `.github/`

The reason it did not pay off: that architecture solves a **coordination**
problem between many engineers. With one developer there is no coordination
cost to reduce, so the tax is paid and nothing comes back. The tell was the
workarounds — a `rubocop:disable` over a helper that only existed to support
the structure, and `Appointment` quietly landing in `app/models` because the
domain layout was too annoying to follow by the fifth domain.

Rule going forward: copy habits, not structure. Structured error codes,
invariants in model validations, UUID keys, request specs at the API boundary,
one validation command, a decisions log — all cheap at any size. Deep domain
folders, monad layers, service objects before there is multi-step logic,
observability plumbing — all expensive and useless at this size. Extract an
abstraction when something hurts, not out of respect for someone else's
codebase.

### Three bugs were hiding in shipped work

`/clinics` and `/procedures` had no Rails route, so two finished pages 404ed
on a direct visit. `User` declared `has_many :reviews` with no Review model
behind it. The search promised procedures and never matched them. All three
survived because nothing tested them — the routes bug even hid a TypeScript
error on the page nobody could open.

### On lint that is never green

Rubocop carried 22 standing offences, all Metrics/Layout noise. A suite that
never passes is a suite nobody reads, so the limits were raised to just above
what this codebase does and the noise cops were turned off. Two `disable`
directives disappeared as a result — they had only existed to survive a config
stricter than the code.

### Auth for a mobile client

The web client's cookie session plus CSRF meta tag cannot work for a native
app. devise-jwt is in, but not with its usual wiring: it dispatches tokens by
matching request paths, and everything here is one `POST /graphql`, so tokens
are issued and revoked explicitly from the auth mutations instead.

Guest booking was an unauthenticated write into a clinic's inbox, so it now
needs a one-time phone code. Rate limits are counted from database rows rather
than a cache, because test and part of development run on a `:null_store` and
a limiter that silently permits everything is worse than no limiter.

### Open questions now

- how discovery pages get rendered for search engines (the one real
  architectural decision left, and it also fixes the repo shape for mobile)
- where the supply of dentists and clinics comes from
- which SMS provider
- whether Tailwind 4's browser floor (Safari 16.4+, Chrome 111+) is acceptable
  for the real audience

## Session 3 (2026-08-25/26): Catching Up To The Reference

Compared the product against `doq.kz`, which is what the developer actually
uses to book a dentist. Two things stood out: the URL scheme we had arrived at
independently matched theirs almost exactly (`/doctors/[city]/[specialty]` vs
our `/dentists/almaty/ortodont`), and their cards carried five things ours did
not — rating, review count, price, photo, and free time slots.

### What shipped

Reviews with ratings, the price of a visit, sorting, a district filter, clinic
opening hours, and — the one that changes how the product feels — picking a
free half hour from the dentist's published hours instead of sending a wish and
waiting.

### The bug the timezone hid

The app ran in UTC while serving a Kazakh product, so every hour anyone saw was
five off: a slot offered as "09:00" was two in the afternoon in Almaty. Nothing
was deployed, so it cost one line to fix.

The sharper half: Rails treats `time` columns as zone-aware, so a schedule's
"09:00" was converted like an instant and a 00:00–23:30 working day came back
out of the database as 19:00–18:30, failing its own check constraint. A
schedule is **wall-clock**, not a moment on a timeline. `:time` is out of
`time_zone_aware_types` now, with a spec pinning it, because a future config
edit would silently undo it.

### Where I was wrong and the code was right

Three times a "failure" was my own test mechanics, not the app:

- 422 on the review form, twice. First I forgot to persist cookies in curl;
  then I grabbed the first `authenticity_token` on the page, which belonged to
  the sign-out button. Rails uses per-form CSRF tokens, so a token is bound to
  the form it was rendered in.
- a district spec asserted a clinic name was absent while that same word sat in
  the search field's placeholder, which I had written myself.
- a slot spec asked for a time that was not on a half-hour boundary, so it
  could never appear in the list.

Worth remembering because each cost more time than the feature: when a check
fails, suspect the harness before the code.

### Two decisions worth keeping

**Reviews are earned.** Only a patient with a completed appointment can leave
one. That link is why the rating means anything, and it removes the need for a
moderation queue in front of every honest review — the reference site cannot
put "После приёма" on a review, and we can.

**Slots without a booking engine.** The dentist publishes hours; the patient
picks a free half hour; the request still goes to the clinic to confirm. No
holds, no reschedules, no calendar sync. A membership with no schedule keeps
the old free-form behaviour, so the feature shipped without migrating anyone's
data and without making an unprepared clinic unbookable.

### Habit that keeps paying

Every cached figure (ratings, cheapest price) and every derived list (slots,
sitemap entries) got a spec for the case that is easy to get wrong rather than
the happy path: hiding a review moves the average, an inactive membership does
not contribute a price, a cancelled appointment frees its slot, a landing page
appears in the sitemap only when something backs it. Those are the assertions
that will still be earning their keep in six months.

