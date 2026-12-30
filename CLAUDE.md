# StomDoc (the repository is still called dentistry)

A dentist discovery and booking marketplace for Almaty, in Russian and Kazakh.
Patients find a dentist, see enough trust signals to choose, and request a time;
dentists and clinics manage their presence and answer requests through one
shared account system. The reference is `doq.kz` for behaviour, not for looks.

The two product priorities:
1. a patient finds the right dentist easily;
2. dentists publish clinical cases with before/after photos.

This file holds what an agent cannot infer from the code. The reasons behind
each rule are in `docs/decisions.md`. Path-specific rules load from
`.claude/rules/` (GraphQL and domain code, views and islands).

## Docs

| File | What it answers |
|---|---|
| `docs/implementation_plan.md` | What is left and in what order (start here for "what next") |
| `docs/decisions.md` | Why things are the way they are |
| `docs/surfaces.md` | What is on the site, what is in the app, and what each still lacks (Russian) |
| `docs/market_research.md` | What other platforms do and what to take (Russian) |
| `docs/product_plan.md` | Product direction |
| `docs/deployment.md` | How it will run: image, processes, env vars |
| `docs/runbooks.md` | What to do when it breaks (Russian) |
| `docs/supply.md` | Where dentists and clinics come from (Russian) |
| `docs/audit-2026-08-30.md` | Outside audit; read its status block first, many findings are closed |
| `docs/learning_notes.md` | The developer's learning log |

## Commands

```bash
bin/ci                          # every check CI runs; green here is green there
bin/rails server                # web (add -p if 3000 is taken)
bin/vite dev                    # assets, port 3036
bundle exec rspec spec/path     # one spec
npm run codegen                 # after a schema or .graphql change
bin/check-design-tokens         # also part of bin/ci
node scripts/build-tokens.mjs   # after editing design/tokens.json (CI runs it with --check)
bin/check-built-assets          # after a production vite build: every url() in the CSS exists (in bin/ci)
```

Development Postgres is the system cluster on port 5433 (`PGPORT` in `.env`).
libvips must be installed for case photos (see README).

## Where things live

| Concern | Where |
|---|---|
| Models (flat, UUIDs, enums) | `app/models` |
| GraphQL types, resolvers, mutations, services | `app/domains/<auth,dentists,clinics,appointments>/{gql,services}` |
| Root query and mutation types | `app/graphql/types/{query,mutation}_type.rb` |
| Auth helpers for resolvers | `app/graphql/graphql_authentication.rb` |
| Public pages (server-rendered) | `app/controllers/*_controller.rb`, `app/views/` |
| Islands (React) | `app/javascript/widgets`, mounted per Turbo visit in `entrypoints/islands.tsx` |
| Signed-in pages (profile, visits, the doctor's pages) | `CabinetController` subclasses, `layouts/cabinet` (menu and phone tab bar from `CabinetHelper`); `/account` is the profile, account deletion through `Auth::Services::AccountDeletion` |
| The doctor's cabinet (profile, schedule and days off, inbox) | `Account::{Doctors,Schedules,DaysOff,Inbox,Memberships}Controller`; the rules shared with the app's mutations in `Appointments::Services::StatusChange`, `Dentists::Services::{ProfileUpsert,DaysOff}`, `ClinicMembershipsManager#respond`; live refresh from `Appointment#refresh_open_pages` (Action Cable, `async`) |
| The clinic's calendar (day, doctor's week), «Мой день» | `Account::CalendarsController`, `Account::{BusyTimes,ClinicDaysOff}Controller`, `Appointments::Services::{Calendar,CalendarColumn,CalendarEvents}`, `CalendarHelper`, `shared/lib/calendar.ts` |
| A clinic in the cabinet (register, card, prices, team) | `Account::{Clinics,ClinicPrices,Memberships}Controller`, `/account/clinics`; rules shared with the app's mutations in `Clinics::Services::{ClinicCard,ClinicPrices}`, `ClinicMembershipsManager#respond/#dismiss` |
| GraphQL documents / generated types | `app/javascript/shared/api/*.graphql`, `…/generated/types.ts` |
| Design tokens | `design/tokens.json` → `node scripts/build-tokens.mjs` → `app/javascript/app/tokens.css`, `mobile/src/lib/tokens.ts` (both generated) |
| Translations | `config/locales/{ru,kk}.yml`, islands: `app/javascript/shared/lib/i18n` |
| Slots for one dentist / for a page | `Appointments::Services::SlotFinder` / `SlotBoard` |
| A page of dentist cards (site lists and the app) | `Dentists::Services::Listing`, prices via `ProcedureOffers` |
| Telegram sign-in (beta: the only way in) | `StartTelegramLogin`/`PollTelegramLogin` mutations, `TelegramLogin`, the bot's webhook `TelegramWebhookController` → `Auth::Services::TelegramUpdate`, Bot API `Auth::Services::TelegramBot` |
| Invitation and moderation messages | `ClinicInvitationNoticeJob`, `ModerationNoticeJob` (`ModerationNotices` on the moderated models) |
| Appointment notifications | `AppointmentNotificationJob` → `TelegramMessageJob` (the bot), `PushNotificationJob` (push, via `Auth::Services::PushSender`) |
| Clinical cases (dentist side) | `Account::CasesController`, `/account/cases`, rules at `/cases/rules` |
| Reports (a case, a review) | `CaseReport` (`/cases/:id/report/new`), `ReviewReport` (`/reviews/:id/report/new`, `reportReview` in the app); both in the admin queue |
| Case photo cleaning | `Dentists::Services::CasePhoto` (libvips) |
| Dentist portrait | `DentistProfile#photo`, `/account/photo`, cleaning in `Dentists::Services::DentistPhoto`; shown via `shared/_dentist_photo` |
| List chips and price line | `Dentists::Services::QuickFilters`, `PriceSummary`, `CaseThumbs` (used by `Listing`) |
| Error pages | `ErrorsController` through `config.exceptions_app` (404 in the site layout, 500 in `layouts/error`) |
| Journal (articles, notes, facts) | `Post` (Action Text body, optional `cover`; without one `journal/_cover` draws an illustration), `JournalController`, `/journal` |
| WhatsApp contact | `WhatsappContact` (`+7XXXXXXXXXX` on `Clinic` and `DentistProfile`), links and messages in `WhatsappHelper`, button `shared/_whatsapp_button`; «Врачам и клиникам» reads `SUPPORT_WHATSAPP` |
| Doctor's education, languages, children | `DentistProfile` columns, edited at `/account/details` (`Account::DetailsController`) and in Avo; price table from clinic prices via `Dentists::Services::PriceList` |
| Procedure catalogue | `db/seeds/procedures.rb` (names ru/kk, everyday search words, variants; `Service.matching`, `Service.grouped`); a live database gets changes through a migration, a fresh one through `db:seed` |
| Procedure guide | `Service#guide` (`guide_*_ru/kk` columns, edited in Avo), `procedures/_guide`, city range `ProcedureOffers#city_range`; seed texts `db/seeds/procedure_guides.rb`, `bin/rails procedures:guides` |
| What a doctor does | `DentistService`, `ProcedureChoice`, `Account::ProceduresController` (`/account/procedures`) |
| How long a doctor's procedure takes at a clinic | `VisitLength`, `Account::VisitLengthsController`; `SlotFinder`/`SlotBoard` take `minutes:`/`service:` |
| Writing a patient in by hand | `Account::PatientEntriesController`, `Appointments::Services::{PatientEntry,KnownPatients,OpenTimes}`; `DemoRecord` tells a demo clinic |
| Clinic hours, doctors' working hours | `Account::HoursController`, `Clinics::Services::WeekHours` (also lists the bookings the new hours no longer cover) |
| Clinic logo and photos | `Account::ClinicImagesController`, `Clinics::Services::ClinicImages` (cleaned like case photos) |
| Changing one's name | `Auth::Services::NameChange`; a public doctor's waits for Avo «Принять новое имя» |
| A clinic and its dentists finding each other | by name on the clinic's page (`account/clinics/_find_dentist`), the link `/account/join/:clinic_id` (`Account::JoinsController`); both sides still confirm; news of it `TeamNoticeJob` |
| Who runs a clinic (owner, admins, invitations) | `ClinicPolicy` (every clinic action asks it), `Clinics::Services::AdminRights`, `ClinicAdminInvitation`, `Account::{ClinicAdmins,ClinicInvitations}Controller` |
| Navigation by role | header `shared/_header`, menu `CabinetHelper#cabinet_menu`; a patient's cabinet has no doctor/clinic blocks, the way in is «Врачам и клиникам» (`/for-clinics`, footer, guest header) |
| Onboarding a clinic's people from the panel | `Avo::Actions::AddClinicStaff` → `Clinics::Services::StaffOnboarding` (answers with a Telegram invite link) |
| Admin and moderation | Avo at `/admin`: home queue `Avo::ToolsController`, sidebar groups `Avo::SidebarComponent::SECTIONS` (a new resource goes there), labels `config/locales/avo.ru.yml` |
| Funnel analytics | `AnalyticsEvent` (closed vocabulary, no personal data), client steps via `EventsController`, last week on the admin home |
| Recurring jobs | `config/recurring.yml`: worker heartbeat, old Telegram sign-in cleanup, visit reminder the day before |
| Booking horizon | `SlotFinder::HORIZON_DAYS` (60): slots, the date filter, card paging and the app all read it |
| Demo data on the dev/demo server | `DEMO_DATA=on`: `bin/rails demo:fill` / `demo:remove` (`db/seeds/demo_data.rb`; generated pictures in `demo_data/images`), the note `shared/_demo_notice`; steps in `docs/deployment.md` |
| CI checks | `config/ci.rb` (Rails), `.github/workflows/ci.yml` job `mobile` |
| Expo app | `mobile/` — its own `AGENTS.md` and `README.md` |
| Cabinet in the app (doctor's profile, clinics, prices, team) | `mobile/src/app/doctor.tsx`, `mobile/src/app/clinics/`, `mobile/src/lib/cabinet.ts`; links from the profile tab |
| Old `/app` addresses | `AppRedirectsController` (301 to the site's pages); the Expo web build that lived there is gone, the app is built for iOS and Android only (`platforms` in `mobile/app.json`) |
| Links that open the app | `AppLinksController::PATHS` (iOS) = `mobile/app.json` intentFilters (Android), mapped to screens in `mobile/src/app/+native-intent.tsx` |

## Invariants

Each is one line; the reasoning is in `docs/decisions.md`.

**Accounts and auth**
- One `User` for everyone. Dentist, clinic admin and membership are attached
  capabilities. Public professional data lives on `DentistProfile` / `Clinic`,
  never on `User`.
- Beta: everyone signs in through the Telegram bot, and nothing else — no
  phone, no code, no password. An account is a confirmed Telegram; booking
  requires one. The only visit without an account is one the clinic's owner or
  admin writes in by hand (`PatientEntry`), behind `PATIENT_ENTRY` (off by
  default: real patients only on a server in Kazakhstan; on the test site demo
  clinics only). A login hands its session only to the client
  holding its secret: once, and the same one again for a minute if the answer
  was lost (never after sign-out). The site's sign-in shows a code the bot has
  to be told, the app's too (`showsCode`); older app builds keep a plain button
  until `TELEGRAM_CODE_REQUIRED`.
- Clinic staff are added from the panel with an invite link; opening it in
  Telegram makes them that person (or hands the roles to their account).
- A clinic's rights come from `ClinicPolicy` only: an owner (who registered
  it) cannot be removed by others and a clinic keeps one; admins come by an
  invitation accepted while signed in. Doctor membership gives no rights.
- A button that books or registers carries `LegalNote` (site and app), and the
  server records `accept_terms!` with it. Changing the legal texts in substance
  means bumping `Legal::VERSION`.
- Web uses the cookie session; API clients send a Bearer JWT. CSRF is skipped
  only for API requests (a Bearer token or `X-Dentistry-Client`), and those are
  authenticated by the token alone, never by a cookie riding along.

**Appointments**
- Requests, not calendars: `pending → confirmed/rejected/cancelled →
  completed`, whitelisted per actor in `StatusChange`; `confirmed → no_show`
  («не пришёл»), only after the visit's time, by the clinic or the doctor.
- Moving a visit goes through `VisitMove`: it confirms a waiting request and
  sends the patient one message with both times.
- One dentist never has two live appointments overlapping in time, at any
  clinic: an exclusion constraint prevents it, the availability check only makes
  the error friendly. It covers the visit's whole length (`duration_minutes`,
  whole half hours); an online request gets the clinic's length for the
  procedure (`VisitLength`), 30 minutes otherwise, never one the client sent.
- The model validates the time too: it can arrive from a stale page or the API.
- A membership with no schedule is booked into the clinic's opening hours; only
  with neither is the time free-form (half hours 09:00–20:00), so an
  un-onboarded clinic stays bookable; the form offers only the ones that would
  be accepted (`Appointments::Services::FreeFormTimes`). A new request is
  never in the past or past the booking horizon; «приём состоялся» only after
  the visit's time.
- Patients are offered only working places at approved clinics
  (`ClinicMembership.listed`): lists, profiles, slots, city pages. A clinic's
  page and its public `dentists` also leave out dentists not yet approved.
- A rejected clinic sees the moderator's reason; saving its card sends it back
  to the queue. Edits of an approved clinic are not moderated again.
- A working membership is never turned back into a request or an invitation.
- Money a person types goes through `TengeAmount`: one number or an error,
  never a guess.
- A doctor leaving a clinic closes their coming visits there and tells the
  patients (`Appointments::Services::MembershipClosure`).
- A doctor's procedures are their own choice (`ProcedureChoice`), never every
  dentist of a clinic with the price. `Service::SUGGESTED_FOR` only pre-ticks
  an unconfirmed list from the specialities. Cases may be for any procedure.
- The clinic (owner or admin) sets opening hours and each doctor's working
  hours; a doctor sees them. Changing hours never touches a booking: the ones
  left outside are listed and the save has to be confirmed; a day off over
  booked visits asks the same way. A save from an outdated hours form is
  refused, also when two arrive at once (`WeekHours#save_unless_changed!`).
- An approved doctor's new name is public only after a moderator accepts it.
- A dentist's days off (`DayOff`) offer no times in SlotFinder or SlotBoard,
  and so cannot be booked. With a `clinic` it is that clinic's closing of the
  day and counts only there.
- «Занято» and breaks (`BusyTime`) never carry a name or a note. Anything that
  takes a doctor's time includes `DentistTime` (a lock, then the check), so a
  visit and a busy time cannot both take it.
- The phone lookup (`KnownPatients`) takes a whole number and searches this
  clinic's visits only. Names and phones go in no address, log, Sentry event or
  push, and a patient written in by the clinic is never named in Telegram.
- In a view, a visit's patient comes from `visit_patient_name`/`_phone`: a doctor
  no longer in the clinic does not see whom it wrote in
  (`Appointment#patient_known_to?`).
- A clinic never sees another clinic's patients: in its calendar the doctor is
  only «занят в другом месте», and the row is never loaded (`CalendarEvents`).
- Request caps are per account (`Appointment.patient_limit_reached?`).
- A new request goes to the dentist and the clinic admins in Telegram, an
  answer to the patient (`AppointmentNotificationJob`). Messages are HTML:
  escape anything a person typed. Every bot message goes through
  `Auth::Services::BotMessage`, in the recipient's language. A patient's own
  cancellation tells the clinic too.
- Times on screen are Almaty's whatever the phone says
  (`shared/lib/datetime.ts` in the islands).
- A journal article or fact is medical information: it cannot be published
  without the dentist who checked it (`Post#reviewed_by_dentist`), and its page
  carries the disclaimer.
- Reviews only come from a completed appointment, one per visit. They publish
  immediately; moderation removes abuse. Anyone can report one
  (`ReviewReport`, site and app); a report hides nothing.
- A clinical case needs a before, an after and the dentist's confirmation of
  the patient's consent. A dentist's first three cases are moderated
  (`DentistCase.initial_status_for`). Every photo goes through
  `Dentists::Services::CasePhoto` before it is stored — never attach a raw
  upload. No full-face views.
- Active Storage is keyed by UUID like everything else; never recreate its
  tables with integer ids.

**Pages and URLs**
- Every page of the site is server-rendered HTML, behind a login too (ADR
  0002); the Expo app is for iOS and Android only. A feature marked "both" in
  `docs/surfaces.md` changes on both sides, or the PR links the task for the
  other. `/app/*` addresses redirect (301) to the site's pages
  (`AppRedirectsController`, one row per old screen).
- Indexing is opt-in: `SEO_INDEXING=on` opens page `noindex`, `robots.txt` and
  the sitemap together (`config.x.indexing`); without it the site is closed.
- Every listing lives at a city address (`/dentists/almaty`). No city redirects
  to the current one; an unknown city is a 404, never a fallback.
- Russian at the bare path, Kazakh under `/kk`. **Path helpers take named
  arguments** (`dentist_path(id: x)`): a positional one lands in `:locale` and
  raises.
- No string in a view: everything goes through `t()`. `spec/i18n_spec.rb` fails
  on a key missing from either language. Use full keys, not lazy ones.
  `PUBLIC_LOCALES` is ru/kk; `:en` exists only for Avo.

**Data and time**
- Runs in `Asia/Almaty`, stores UTC. `:time` columns are wall-clock and stay out
  of `time_zone_aware_types`.
- `rating_average`, `reviews_count`, `consultation_price_from` are cached on the
  record and recomputed with `update_column`, not `update`.
- Models: UUID ids, enums for statuses, explicit `dependent:` on associations,
  validations on public-facing data.
- Prices go through the `money` helper.
- Solid Queue on the app database. Development runs jobs inline, tests use
  `:test` (assert enqueued, then `perform_enqueued_jobs`).
- Search is ILIKE (`DentistProfile.search`). No search engine or geospatial
  stack until ILIKE measurably fails. Distance ("Рядом") is decimals on
  `Clinic` and a formula in SQL (`GeoPoint`), not PostGIS. A patient's point is
  rounded to ~100 m and never stored.
- A migration outside a transaction must survive being run again halfway
  (`Migrations::RepeatableIndex`).
- Migrations go through `strong_migrations`. When it stops one, follow its
  recipe; wrapping the code in `safety_assured` needs a comment saying why.
- Analytics events (`AnalyticsEvent`) never identify a person: no user id,
  phone, name or free text. A new event or property is added to `EVENTS` on
  purpose; anything else raises.

**Design**
- Colours only from the tokens (`canvas`, `surface`, `sand`, `line`, `ink*`,
  `pine*`, `gold*`, `clay`), defined once in `design/tokens.json` for the site
  and the app. Never Tailwind's palette; `bin/check-design-tokens` enforces it.
  No colour literal in an app screen either. Lora (`font-display`) for headings and names, Manrope for the
  rest, self-hosted. Warm minimalism, the opposite of the reference's blue
  portal.
- A dentist's portrait goes through `Dentists::Services::DentistPhoto`
  (cleaned like a case photo, cropped square) before it is stored.

## Boundaries

- **Always**:
  - run `bin/ci` before calling work done;
  - add a test with a behaviour change (request specs at the API boundary, auth
    and permissions first);
  - keep `ru` and `kk` in step;
  - update the doc a change makes stale in the same commit.
- **Ask first**:
  - a new gem or npm package;
  - a schema change that drops or rewrites data;
  - anything touching auth, the Telegram sign-in trust chain or request caps;
  - deleting files;
  - a force push.
- **Never**:
  - edit `generated/types.ts` by hand;
  - add a Tailwind palette class;
  - reach into `context[:current_user]` from a resolver;
  - put patient data in logs, Sentry, push payloads or fixtures;
  - commit `.env` or secrets.

## Verification

"Done" means:
- `bin/ci` is green;
- for a UI change, the page was opened in the running app and checked in both
  languages;
- the answer says plainly what was not checked.

The coming Expo app adds a rule: a mobile UI change is run on a simulator or a
device, and the platform that could not be checked is named.

## Avoid

- Copying a large team's structure. Copy habits — structured error codes,
  invariants in validations, request tests at the boundary — not layers. If a
  pattern needs a workaround to keep working, it is not paying rent.
- Gems before there is code that uses them.
- A full scheduling engine, a public/private schema split, or admin and back
  office work ahead of public discovery.
- Treating `User` as the dentist's public entity.

## Now

Priorities and their order live in `docs/implementation_plan.md`. In short:
- the move to ADR 0002: the cabinet is Rails pages, `/app/*` redirects and
  the Expo web build is gone; next the app's missing screens from
  `docs/surfaces.md` (`hokage-ops`, `docs/research/migration-plan.md`,
  «v2 → dentistry»);
- the procedure page and clinical cases with photos, built locally;
- the beta runs on stomdoc.hokage.dev (Finland, closed to search engines until
  `SEO_INDEXING=on`, Telegram-only sign-in);
  the public launch moves to PS Cloud and `stomdoc.kz` (data must live in KZ);
- supply: where dentists and clinics come from;
- the Expo app, professional side first.
