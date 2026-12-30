# Decisions

Why the project is the way it is. Each entry is the choice, what was turned
down, and the reason, so that a reason is not lost when it stops being obvious.
`CLAUDE.md` keeps the one-line rule and links here.

Add an entry when a choice is expensive to reverse or keeps being questioned.
When one is overturned, say so in the entry and point to the new one rather than
deleting it.

## Product

### Requests, not calendars
- **Picked**: an appointment is a request — patient, dentist, clinic, time —
  that the clinic moves through `pending → confirmed / rejected / cancelled →
  completed`. Times are offered from the dentist's published hours.
- **Rejected**: a full scheduling engine. Clinics already run a calendar
  somewhere. Competing with it before the marketplace has supply is building
  the back office before the shop.
- **Revised 2026-12-29, the owner's decision**: the clinic gets a calendar of
  its own (`/account/calendar`), because free times on the site are true only
  when every visit is in it. Still a calendar, not a CRM: no medical records,
  cash desk, stock, payroll or mailings.

### The clinic's calendar
- **Decided 2026-12-29**, from the owner's own practice as a dentist: the
  clinic's administrator keeps the schedule. So the main screen is the day with
  all doctors side by side on a computer, and it is the first page of the
  clinic's cabinet; a phone shows one doctor's day as a list.
- **Picked**: a server-rendered page (`Account::CalendarsController`,
  `Appointments::Services::Calendar`) with one Turbo frame for the panel; the
  script only closes the panel, moves the line of the current time and keeps an
  open panel through a live refresh.
- **Another clinic's patients never reach the page.** For a doctor working in
  two clinics the other visits are read as times only (`visits_elsewhere`
  plucks no names) and shown as «Занят в другом месте».
- **«Занято» and one-off breaks** (`BusyTime`) have no name and no note, in the
  table and in the form: they may be used before patients' data may be stored,
  and nothing about a patient can be typed into them. They hold the doctor's
  time at every clinic; another clinic sees «Занят в другом месте». A clinic
  frees its own, the doctor frees theirs (and the only clinic they work in may).
- **A clinic closes a day for its doctor** (`DayOff#clinic`) at that clinic
  only; the doctor's own day off stays everywhere and stays theirs to remove.
- **Visits and busy times cannot overlap, though they are two tables.** Each is
  kept apart within itself by an exclusion constraint; across them no
  constraint is possible, so every save that takes a doctor's time first takes
  that doctor's advisory lock and then looks (`DentistTime`). Rejected: storing
  «занято» as an appointment without a patient, which every list, message and
  count of appointments would have to exclude.
- **A visit's length** is half an hour unless the clinic sets another for a
  doctor's procedure (`VisitLength`, `/account/clinics/:id/doctors/:id/lengths`).
  A patient booking from that procedure's page sees only times it fits into, and
  the server takes the length from the clinic's setting, never from the request.
  Lengths and starts are whole half hours: that is the grid patients book by.
- **Moving a visit** (`VisitMove`) is the clinic's or the doctor's. It answers a
  waiting request too: the clinic named the time, so the visit is confirmed and
  the patient gets one message with the old and the new time, and may still call
  it off. The clinic may go outside the doctor's hours (offered apart), never
  onto taken time or a day off. The doctor stays the same: another doctor is
  another visit. Changing only the length tells nobody.
- **«Не пришёл»** (`no_show`) can be said once the visit's time has come. It
  frees the rest of that time, gives no review, sends the patient nothing, and
  can still become «приём состоялся» when they come late.
- **Writing a patient in** (`PatientEntry`, 2026-12-29, the owner's decision):
  the clinic's owner and admins enter a phone, a name and a length for somebody
  who called or came. It is the one booking without an account: it is confirmed
  at once, sends nobody a message, and keeps who entered it. Doctors do not get
  the right with their membership.
- **Off by default** (`PATIENT_ENTRY`). A name and a phone of a real person may be
  stored only in Kazakhstan, and the beta's server is in Finland. On the test
  site (`DEMO_DATA=on`) it works for demo clinics only, which are told apart by
  their computed ids (`DemoRecord`), not by anything a person could type.
- **«Who is calling»** (`KnownPatients`) looks up a whole number among the visits
  of this clinic alone. No part of a number, no other clinic, no hint that
  somebody is known elsewhere. The request is a POST, so the phone is in no
  address; `guest_name`, `phone` and `comment` are filtered from logs, and
  Sentry gets no SQL, because query log tags write the values into it.
- **A written-in patient belongs to the clinic**, not to its doctor: a doctor
  taken off the team keeps the time and the procedure of those visits and no
  longer sees the name or the phone (`Appointment#patient_known_to?`; pages use
  `visit_patient_name`). Telegram and push never name them: the message has the
  time and a link. The patient of a request from the site stays visible, they
  chose that doctor themselves.
- **No names in any log**: `TelegramMessageJob` keeps its arguments out of the
  log, PostgreSQL's errors come without the refused row
  (`config/initializers/postgresql_errors.rb`), and the database container does
  not write refused statements (`docker-compose.yaml`). A managed PostgreSQL
  needs the same two settings.
- **Rejected for now**: a patients table. The name and phone live on the visit,
  as they did for guests; a card with notes comes after the pilot.
- **Addresses** are under `/account/calendar`, not `/account/clinics/…`: the
  latter open the installed app, which has no calendar yet.
- **Rejected**: a JavaScript calendar library. The page is a grid of blocks, and
  a library would bring its own look, dates and time zones.

### One account system, and a patient is created from the booking
- **Picked**: one `User` for everyone. Dentist, clinic admin and membership are
  capabilities attached to it. Booking with a proved phone and a name creates
  the patient's account, whose password nobody has seen; email is optional.
- **Rejected**: separate logins per role, and a nameless guest row per booking.
  A guest row could never sign in, see its visits or review the appointment.
- **The trust chain**: every account starts with a phone somebody answered.
  Registration asks for a one-time code, booking creates patients from one, and
  signing in with a code is itself a proof. That is why booking can trust a
  signed-in patient without asking again. Weakening any link means changing
  that check too.

### The city is a decision made once, in the header
- **Picked**: the city is chosen in the header, remembered in a cookie, and
  every listing lives at a city address (`/dentists/almaty`). A listing without
  a city redirects to the city being browsed. A city nobody practises in is a
  404.
- **Rejected**: a city filter on every page (the reference does that), and
  falling back to another city under a canonical URL that names the wrong one.
- Nothing is hard-coded to Almaty. The picker has one entry until there are
  more.

### Russian at the bare path, Kazakh under /kk
- **Picked**: so every URL already published and indexed stays the same.
  `hreflang` links the pair.
- `:locale` is the first dynamic segment of every public route. That is why
  path helpers must take named arguments: a positional one lands in `locale`.
- `I18n.available_locales` also has `:en`, for the Avo staff panel only.

### Reviews are earned by a completed appointment
- **Picked**: the appointment is both the entitlement and the proof. Reviews
  publish immediately; moderation exists to take abuse down, not to let honest
  reviews through. One review per visit, for the dentist or the clinic.
- **Rejected**: open reviews. Most local platforms take them, and that is why
  nobody trusts the ratings (see `docs/market_research.md`).

### Search is ILIKE
- **Picked**: `DentistProfile.search` matches name, specialisation, clinic and
  procedure with ILIKE.
- **Rejected for now**: a search engine and geospatial infrastructure. Revisit
  when ILIKE measurably stops being enough, not before.
- The map is Leaflet with OpenStreetMap: no key and no fee while traffic is
  small, and the tiles can be muted to the palette, which a Google or 2GIS
  embed would not allow. People still get 2GIS one tap away, because that is
  where Almaty looks places up.
- "Рядом" did not change that: clinics carry latitude and longitude as plain
  decimals and the distance is a great-circle formula in SQL. A few dozen
  clinics per city do not need PostGIS or a spatial index. The patient's point
  is rounded to about 100 m in the browser, the app and the server, and is
  never stored: it sorts one page and is gone.

### Design: the reference's patterns, not its look
- **Picked**: warm minimalism — off-white paper ground, warm greys, one pine
  accent, type carrying the page.
- **Why**: doq.kz is a blue portal. Copying its interaction patterns (slots on
  the card, filters behind one button, a booking dialog) is what this kind of
  product is. Copying its look made the site read as a clone.
- **Revised 2026-12-14 («Тёплая клиника», stage 1)**: the first version was so
  bare it read as unfinished, and initials where faces should be read as
  empty. Kept: the paper ground, pine, no gradients. Changed: Lora for
  headings and names, Manrope for the interface (both self-hosted with
  Cyrillic, so Kazakh letters render); a gold for ratings and a clay accent;
  larger radii; one soft shadow, for what floats or lifts on hover; real
  photos of dentists and clinics. The list takes its layout from the audit's
  direction C — quick chips over the list, a compact card with the proof
  (badges, before/after thumbnails) and three nearest times — without the
  map for now. Numbers on the home page come from the database and hide when
  they are zero: no invented figures.
- Colours are named tokens in `design/tokens.json` (see "One token file for
  the site and the app"). The shadcn HSL variables point at the same palette
  so an island cannot drift from its page. `bin/check-design-tokens` enforces
  that no Tailwind palette class leaks back.

## Architecture

### Server-rendered discovery, client-rendered account
- **Superseded on 2026-12-15 by ADR 0002 in `hokage-ops`**: every page of
  the site, behind a login too, is HTML from Rails. See "Client architecture:
  ADR 0002".
- **Picked** (settled): a page a stranger has to find through search is HTML
  from Rails; a page behind a login is rendered by the client. React is left
  with the islands; since ADR 0001 the client behind the login is the Expo
  app's web build at `/app`, and `/account` redirects there.
- **Rejected**: Next.js. Its one extra benefit — a data layer shared with a
  future Expo app — is available without it, because the Radix and Tailwind UI
  cannot be shared with React Native anyway.
- Measured after the move: text visible without JavaScript went from zero to
  935 characters on the home page and 1824 on the dentist list.

### Web and mobile: the Rails site plus a separate Expo app on one API
- **Superseded on 2026-12-14 by ADR 0001 in `hokage-ops`**
  (`docs/decisions/0001-client-architecture.md`), in the part about
  react-native-web: the product after sign-in is now the one Expo app, built
  for iOS, Android and the web under `/app`. The public site stays on Rails
  as below. See "Client architecture: ADR 0001".
- **Decided 2026-10-13.**
- **Picked**: keep the Rails site, and add one Expo (expo-router) app in this
  repo as `mobile/`, for patients, dentists and clinic admins. It shares:
  - the GraphQL schema and generated types;
  - the ru/kk strings and the colour tokens;
  - the phone, code and price formats.
  
  Screens are not shared.
- **Rejected**:
  - **Hotwire Native.** Its strength is reusing server-rendered views, but the
    app's first screens (inbox, push, before/after camera upload) are native
    jobs. A Rails site in native chrome also risks App Store guideline 4.2
    rejections.
  - **One Expo codebase for web too** (react-native-web, the Bluesky way). It
    would mean rewriting the site, and Expo's web rendering is still weak for
    search, which is where patients come from.
- **Risk**: booking, codes and reviews exist in two interfaces and can drift.
  The answer is that every rule lives on the server — model validations, the
  partial unique index, typed GraphQL errors — and the app only displays them.
- `duel` is already built this way, and stays so. What the two projects share
  is the playbook (EAS, Sentry, push, release checklist), not code.

### Client architecture: ADR 0001
- **Superseded on 2026-12-15 by ADR 0002 in `hokage-ops`**, in the part
  about the product after sign-in being the Expo app and its web build at
  `/app`. The cookie session for the web, the JWT in `expo-secure-store`,
  GraphQL with codegen, one token file and the phone-number sign-in before the
  App Store stay. See "Client architecture: ADR 0002".
- **Decided 2026-12-14** by the owner, for every hokage product
  (`hokage-ops`, `docs/decisions/0001-client-architecture.md`; the steps for
  this repo are in `docs/research/migration-plan.md`, section «dentistry»).
- **Picked**:
  - the public layer stays Rails as it is: catalogue, profiles, SEO, `/kk`,
    and a patient's booking without installing anything;
  - the product after sign-in is the one Expo app in `mobile/`, built for
    iOS, Android and the web. The web build is static (`web.output:
    "single"`), served by Rails under `/app`, with no Node server;
  - the web build rides the Rails cookie session (httpOnly, `SameSite=Lax`,
    CSRF); the phone apps keep their JWT in `expo-secure-store`; nothing goes
    to `localStorage`;
  - GraphQL with codegen stays (a recorded deviation from the REST/OpenAPI
    standard); the app reads it through TanStack Query;
  - one token file, `design/tokens.json`, for the site and the app.
- **Rejected**: Expo for the public pages too (a Node server per product and
  a rewrite of a site whose SEO works); two web clients (every screen twice);
  a Telegram Mini App.
- Sign-in stays Telegram-only for now. A phone-number sign-in must exist
  before the first App Store submission; until then TestFlight and internal
  testing only.

### Client architecture: ADR 0002
- **Decided 2026-12-15** by the owner, for every hokage product
  (`hokage-ops`, `docs/decisions/0002-client-architecture.md`; the reasons
  in `docs/research/client-architecture-v2.md`, the steps for this repo in
  `docs/research/migration-plan.md`, section «v2 → dentistry»).
- **Picked**:
  - the site is the whole product on Rails: the public pages and everything
    after sign-in (visits, the doctor's cabinet, clinics, the inbox), ERB with
    Turbo (Drive, Frames, Streams), Tailwind on the tokens, React islands only
    where nothing else will do. On a computer it is a site (header, wide
    content, tables), on a phone the same templates with a bottom bar;
  - the Expo app in `mobile/` is built for iOS and Android only
    (`platforms: ["ios", "android"]`). Its web build and `/app` go; old
    `/app/*` addresses redirect (301) to the matching pages of the site and
    stay in the app-site association, so links already sent still open the
    installed app;
  - the main scenarios exist on both sides. What is only on the site, and
    why, is in `docs/surfaces.md`, a copy of this product's section of
    `hokage-ops/docs/surfaces.md`. A PR that changes a feature marked "both"
    changes both sides or links the task for the other one.
- **Rejected**: Hotwire Native (an app made of web pages, App Store 4.2 risk,
  the finished Expo app thrown away); the Expo web build with a desktop layout
  (every screen twice in `*.web.tsx`, no real tables or links, and the
  patient's path still split between two web interfaces).
- **Turbo on the whole site** (PR 2 of the move): Drive everywhere, so the
  islands mount on `turbo:load` and unmount before Turbo caches a page; a
  signed-in page says `turbo-cache-control: no-cache`, `Cache-Control:
  private, no-store` and `noindex`. One layout for the signed-in pages
  (`layouts/cabinet`): the public header and footer, a menu on a computer,
  the app's tabs at the bottom on a phone. **Rejected**: Drive only on the
  signed-in pages (two kinds of navigation on one site, and the standard
  asks for Drive everywhere); Stimulus before there is a controller to write.
- **The doctor's cabinet on the site** (PR 3): `/account/doctor`,
  `/account/schedule`, `/account/inbox`. A rule the app and the site share is
  one domain service both call (`Appointments::Services::StatusChange`,
  `Dentists::Services::ProfileUpsert`, `DaysOff`,
  `ClinicMembershipsManager#respond`); a mutation and a controller only
  translate. An open inbox or visits page refreshes itself when an appointment
  changes (`Appointment` broadcasts a Turbo refresh, the page morphs). Action
  Cable stays on the `async` adapter: every broadcast and every subscriber is
  in the one Puma process. Every broadcast today comes from a web request
  (controllers, GraphQL, Avo, the bot's webhook); the jobs touch appointments
  only with `update_all`, which broadcasts nothing. A job's broadcast would
  still arrive, because Solid Queue runs as threads of Puma (`:async` mode),
  not a forked process: checked locally with a real Puma and WebSocket client
  (async: delivered; fork: lost; a runner: lost). `spec/config/cable_spec.rb`
  pins that setup. **Rejected for now**: `solid_cable` as the standard
  asks (a gem and a table to serve one process; it is the step when a worker
  container comes back); Turbo Streams carrying the rows (a refresh re-reads
  the page with the viewer's own permissions, so nothing private travels in a
  broadcast).
- **A clinic on the site** (PR 4): `/account/clinics` (the list, a new clinic,
  one clinic's prices, team and card), the same way: `ClinicCard`,
  `ClinicPrices` and `ClinicMembershipsManager#dismiss` serve the mutations
  and the controllers. The procedure is a plain `<select>` grouped by service
  (the app's search box exists because a phone app has no good select; a
  browser has one, and it works without JavaScript).
- **Reporting a review** (PR 5, App Store 1.2): `ReviewReport`, from the
  site and the app, signed in or not, like a case report. Unlike a case
  report, no reason hides the review: a review is what a dentist most wants
  gone, and a privacy reason cannot be checked without reading it. The
  moderator hides it (Скрыть) and closes the report. One open report per
  person and review; the site's form is rate-limited, the mutation is not (a
  report only adds to the queue).
- **`/app/*` redirects** (PR 6): one table, one row per old screen, 301 to
  the site's page; an address it does not know opens `/account`; `?lang=kk`
  (or the build's cookie) becomes `/kk`; the rest of the query is kept. The
  app now claims the site's own pages it has a screen for (iOS in
  `AppLinksController::PATHS`, Android in `app.json`, a spec keeps the two
  equal) as well as the old `/app/*`, and `+native-intent.tsx` maps a cabinet
  page to its screen. **Rejected**: claiming all of `/account/*` (photo,
  details, the list of cases and deletion have no screen in the app, and a
  claimed link the app cannot show is a dead end on the phone).
- **The web build is gone** (PR 7): `mobile/app.json` says `platforms:
  ["ios", "android"]`, the `*.web.ts(x)` files, `react-native-web`,
  `react-dom`, `bin/build-app-web`, the Dockerfile's `app-web` stage, the
  `AppWebCache` middleware and CI's web export are removed, and with them the
  app's cookie-session branch (`COOKIE_SESSION`, `LOGOUT`, the CSRF token).
  Every screen the build had was checked against a page of the site first
  (the table in the PR). The server keeps `pollTelegramLogin`'s cookie
  answer: the site's sign-in island uses it. The image no longer installs
  the app's dependencies; its size and build time are in CI's summary.
- Unchanged from ADR 0001: the cookie session for the site, the JWT in
  `expo-secure-store` for the app, GraphQL with codegen (the recorded
  deviation), push through the bot and `expo-notifications`, and the
  phone-number sign-in before the first App Store submission.

### One token file for the site and the app
- **Picked**: `design/tokens.json` holds the colours, fonts, shadows and radii.
  `node scripts/build-tokens.mjs` writes `app/javascript/app/tokens.css`
  (Tailwind `@theme` and the shadcn variables, as HSL computed from the same
  colours) and `mobile/src/lib/tokens.ts`. Both outputs are committed; CI runs
  the script with `--check` and fails when either is stale. The same pattern
  as duel's PR #42.
- **Rejected**: keeping `mobile/src/lib/theme.ts` as a hand-made mirror. It
  had already drifted: the app's canvas, sand and line were a different warm
  white from the site's.
- Light only: neither the site nor the app has a dark theme yet. When one
  comes, `color` splits into `light` and `dark` like duel's.

### The app on the web: a static build under /app
- **Superseded on 2026-12-15 by ADR 0002 in `hokage-ops`**, with PR #53
  ("Remove the React account area: /account opens the app"): the site after
  sign-in becomes Rails pages, `/account` stops redirecting to `/app`, the
  web build goes, and `/app/*` redirects (301) to the site. Until those steps
  land, what is below is how it still works. See "Client architecture: ADR
  0002". All of them have landed (PR 7 of the move removed the build); what
  follows is history.
- **Picked**: `npx expo export --platform web` (`web.output: "single"`,
  `experiments.baseUrl: "/app"`) is built into the image and served by Rails.
  `bin/build-app-web` puts the bundle in `public/app` and the page in
  `lib/app_shell/index.html`; `AppShellController` serves that page for `/app`
  and every path under it, adding the CSRF meta, the bot's name and the
  language (`?lang=`, then a link from `/kk/…`, then the `app_locale`
  cookie). The page is `no-cache` and `noindex`; `_expo/` and `assets/` are
  hashed and cached for a year (`AppWebCache`). No Node at runtime.
- The web build signs in through the same Telegram bot as the site and lives
  on the site's cookie session: `pollTelegramLogin` without the app header
  calls `sign_in` and returns a CSRF token, every request carries
  `X-CSRF-Token`, nothing goes to `localStorage`. Platform files
  (`*.web.ts(x)`) hold the differences: credential, API client, Telegram
  start (the `t.me` window opens inside the click, or the browser blocks it),
  dialogs, date input, no push. Signing out reloads `/app`: Rails resets the
  session, so the page's CSRF token is spent.
- A clinical case from the web build opens the site's form
  (`/account/cases/new`): `POST /api/cases` takes a Bearer token only, and
  opening it to the cookie would mean CSRF on a multipart upload for one
  screen.
- The installed app claims `/app/*` as well as the dentist profile
  (`AppLinksController`, `app.json`): a link to a request or the cabinet opens
  the same screen on the phone, and `+native-intent.tsx` drops the `/app` and
  `/kk` prefixes the web needs. The web build's files (`/app/_expo`,
  `/app/assets`) are excluded. (Since ADR 0002 the site's own cabinet pages
  are claimed too, and `/app/*` redirects in a browser.)
- The React account area (`AccountPage`, react-router) is gone: its screens
  were compared one by one with the app's first (PR #51). `/account?tab=…`
  redirects to the same screen at `/app`, keeping Kazakh. RTK Query stays,
  against the migration plan's wording: the public islands (booking,
  sign-in, a dentist and a clinic finding each other) use it, and the public
  layer stays as it is. Only their operations are left in
  `shared/api/*.graphql`.
- **Rejected**: an SSR or a Node server for the app (the public pages already
  are server-rendered); JWT in the browser.

### Models are flat in app/models
- **Picked**: domain folders (`app/domains/*`) hold GraphQL types, resolvers,
  mutations and services; models stay flat.
- **Rejected**: models in `app/domains/*/models` with a Zeitwerk `collapse`
  initializer. It cost about 30 lines of autoload plumbing and gave nothing back.
  The newest model (`Appointment`) had already drifted into `app/models`.
  Domain folders solve coordination between many engineers, which this project
  does not have.

### One GraphQL schema, bounded
- **Picked**: one schema with explicit public, session-aware and private
  sections. `max_depth`, `max_complexity` and `max_query_string_tokens` sit well
  above what the app's own documents need, because `/graphql` is public.
- **Rejected**: separate public and private schemas, until one schema actually
  hurts.
- If a legitimate query trips a limit, raise it on purpose and say why.

### The staff panel is Avo, shaped around the work
- **Picked**: Avo (free edition) at `/admin`. It replaced a 391-line hand-built
  moderation page whose every model change touched a resolver, a mutation, a
  document, the generated types and a component; it also gave every model an
  interface for the first time. Two people use it, with no design or SEO
  requirement.
- **Shaped** so it reads as this product rather than a database browser: it
  opens on "Ждёт решения" (`Avo::ToolsController#queue`), the sidebar is grouped
  by task (`Avo::SidebarComponent::SECTIONS`, an ejected component — the free
  edition has no menu editor), labels and statuses are Russian
  (`config/locales/avo.ru.yml`, `Avo::Labels`), and each decision is its own
  button (`Approve`, `Reject`, `HideReview`, `RestoreReview`).
- **Rejected**: our own admin. Revisit when people outside the team (clinic
  operators, support) need screens Avo cannot give — and even then, prefer
  adding pages to Avo over starting again.
- The ejected sidebar must be re-ejected after a major Avo upgrade, with
  `SECTIONS` re-applied. A new resource is not in the sidebar until it is
  placed in `SECTIONS`.

### Consent is given by the button, and recorded with its version
- **Picked**: every button that books or registers carries a line saying that
  pressing it accepts the terms (`/terms`) and gives consent to processing
  (`/consent`), with links (`LegalNote` on the site and in the app). The server
  records the acceptance on the user when the booking or the account is made:
  `terms_accepted_at` and `terms_version` (`Legal::VERSION`), so the date and
  the text agreed to can be shown on demand.
- **Rejected for now**: a separate checkbox. It is one more step in the
  funnel this product exists to shorten; whether the law asks for it is on the
  list for the lawyer.
- The texts are drafts in `config/locales` until a lawyer reads them, and the
  operator is `LEGAL_ENTITY_NAME` because there is no legal entity yet.

### Two ways in: cookie session and Bearer token
- **Picked**: the web client rides a Devise cookie session; API clients (the
  coming app) send `Authorization: Bearer <jwt>`. `Auth::Services::AccessTokens`
  issues and revokes tokens.
- **Rejected**: devise-jwt's path-based dispatch. It is meaningless when
  everything is one `POST /graphql`. `GraphqlController` skips CSRF only for
  API requests (Bearer or `X-Dentistry-Client`), and authenticates those by
  the token alone (`AccessTokens.user_for`), never by a cookie riding along.
- **Signing out** of the site ends every web session of the account
  (`User#end_web_sessions!`: the random password, whose salt Devise keeps in
  the session, is replaced), so a copy of the cookie stops working. The app's
  sign-out revokes its token (`logoutUser`, `JwtDenylist`). Added 2026-12-16
  after the security audit.

### One-time codes over Telegram first, SMS later
- **Decided 2026-10-13.**
- **Picked**: Telegram's Gateway API for codes, ported from duel. It costs
  $0.01 a code and needs no contract and no sender name registered with the
  operators, so booking can work before an SMS provider exists.
- **Sent inside the request, not from a job.** Only the gateway's answer says
  whether the number has Telegram. A patient whose code is not coming hears
  `CODE_DELIVERY_FAILED` at once, and the code is taken back so it does not use
  up their allowance.
- **Limits**:
  - It reaches only numbers with Telegram, and the user has said not everyone
    has it.
  - It sends codes only, so appointment notifications still need SMS.
  
  An SMS provider remains on the plan as the fallback for codes and the channel
  for notifications.
- The interface names the channel from a `code-channel` meta tag, so "Код из
  Telegram" becomes "Код из SMS" by configuration alone.

### Password reset by SMS code
- **Picked**: a one-time code to the phone. Devise's `:recoverable` and its two
  columns are gone.
- **Why**: email is optional, so a mailbox cannot be the recovery route.

### Background jobs on Solid Queue, on the application's database
- **Picked**: Solid Queue on the main Postgres, with its tables from an ordinary
  migration in `db/schema.rb`. Production runs it inside Puma
  (`SOLID_QUEUE_IN_PUMA`, async mode: threads, no fork). A separate `bin/jobs`
  container cost ~330 MB on a shared 3.7 GB server for a few texts an hour;
  the heartbeat still catches jobs that stop.
- **Rejected**: a second database for a table that sees a few rows an hour.
- **Development runs `:inline`.** A third process is friction, and a phone code
  sitting in a queue nobody drains would silently break local booking. Inline
  still serialises arguments, so ones that cannot round-trip fail here first.
- **Finished jobs are deleted** (`preserve_finished_jobs = false`), because the
  one-time code travels in a job's arguments.
- Put work in a job when a request should not wait for it or when it talks to
  somebody else's server — not to look asynchronous.

### Wall-clock time columns
- **Picked**: the app runs in `Asia/Almaty` and stores timestamps as UTC, but
  `:time` is **out** of `time_zone_aware_types`.
- **Why**: schedule and opening-hour columns mean "nine in the morning where the
  clinic stands", not an instant. Letting Rails convert them turned a
  00:00–23:30 day into 19:00–18:30. Do not put it back.

### Double booking is impossible in the database
- **Picked**: two live appointments (pending or confirmed) of one dentist cannot
  overlap in time, at whatever clinic: an exclusion constraint on the dentist and
  the time from `requested_at` for `duration_minutes`
  (`appointments_dentist_time_free`, `btree_gist`; until 2026-12-29 always half
  an hour, which every older visit keeps). The older partial unique index per clinic stays. The
  availability check is only there for a friendly error (`SLOT_UNAVAILABLE`),
  and SlotFinder and SlotBoard count the dentist's visits at every clinic.
- **Why**: a check followed by an insert is a race, and a dentist is one person:
  a guarantee per clinic let two patients be confirmed for the same morning in
  two places (2026-12-28). The model validates the time too, because it can
  arrive from a stale page or straight from the API.
- **Overlaps made before the rule** are kept: the migration marks all but one of
  each group `overlap_allowed` (the confirmed one, then the older one, stays
  guarded) and deletes and cancels nothing. People answer them.
- **One answer to a request**: a status change re-reads the row under a lock, so
  two admins, or a patient and the clinic, cannot both act on `pending`.

### Request caps follow authentication, not row existence
- **Picked**: signed in, the patient cap; otherwise the phone cap. The phone cap
  counts across `patient_id` and `guest_phone`.
- **Why**: so creating an account from a booking cannot be used to buy a bigger
  allowance.

### Cached figures with update_column
- **Picked**: `rating_average`, `reviews_count` and `consultation_price_from`
  live on the record, so a list can show and sort by them without an aggregate
  join per row. The writing model's callback recomputes them with
  `update_column`.
- **Why `update_column`**: validations there would recurse.

### Clinical cases: photos by stage and view, consent, earned trust
- **Decided 2026-10-13.**
- **Photos.** A case is a set of photos, each with a stage (before, during,
  after) and a view (front, right, left, upper, lower, smile, X-ray, other).
  Rejected: one before/after pair. Real cases have stages and several views, and
  the same view is what gets compared.
- **No full-face photos for now.** They identify the patient. They can come
  later, with a separate consent for the face.
- **Consent.** The dentist confirms the patient's written consent with every
  case; the time is stored. Withdrawn consent means the dentist deletes the
  case.
- **Moderation.** A dentist's first three cases are moderated. After that new
  ones publish straight away, unless the dentist had a case rejected in the
  last 90 days. Rejected: moderating everything (slow, and constant moderator
  work) and publishing everything (an approved dentist can still upload a face
  without meaning to). Approving the dentist checks who they are; it says
  nothing about each photo.
- **Cleaning.** Every upload is re-encoded with libvips before it is stored:
  - rotated upright;
  - all metadata (GPS, phone model, time) dropped;
  - capped at 2400px;
  - renamed, because a file name is often the patient's name.
  
  The type is read from the bytes.
- The rules for dentists are a public page (`/cases/rules`), and the short
  version is in the upload form, from the same translation keys.
- **Reports.** Anyone can report a case, with or without an account, because
  the person who needs it most is a patient who never registered.
  - "The patient can be recognised" and "this is me and I did not consent" take
    the case off the site at once, until a moderator looks.
  - Other reasons wait with the case still up.
  - A rate limit (5 an hour per address) keeps a competitor from taking cases
    down in bulk, and the moderator puts a case back with one action.

### The app uploads case photos as multipart, not through GraphQL
- **Decided 2026-10-14.**
- **Picked**: `POST /api/cases`, multipart, with the Bearer token, in an
  `ActionController::API` (no session, no CSRF). Everything else the app does
  stays on `/graphql`.
- **Rejected**:
  - GraphQL multipart uploads: a gem and a spec extension, for one form.
  - Active Storage direct uploads from the phone: the client must compute an
    MD5 of each file. The originals would also reach storage before the server
    could strip their metadata.
- **One rule set**: `Dentists::Services::CaseSubmission` serves both the web
  form and the app, so cleaning, the before/after rule, consent and moderation
  cannot drift apart.

### WhatsApp is a contact, not a booking channel
- **Decided 2026-12-14.** In Almaty people talk to clinics in WhatsApp, so a
  clinic (and a dentist, if they want) can publish a number, and the clinic
  page, the profile, the booking form and «Мои записи» offer «Написать в
  WhatsApp» as a `wa.me` link with a prefilled message naming the doctor and
  the clinic.
- **Booking stays a request through Telegram.** WhatsApp carries no request,
  no status and no sign-in; a chat started there is the clinic's own.
- **Stored as `+7XXXXXXXXXX`**, normalised from whatever the person typed
  (8…, spaces, brackets), so a link always works. Kazakhstan numbers only.
- **The message is in the page's language**: a patient on `/kk` writes in
  Kazakh.
- Clicks are counted as `whatsapp_opened`, with no properties.

### Doctor's prices come from the clinics
- **Decided 2026-12-14.** The price table on a profile is built from the
  clinics' `ClinicService` prices and the visit price of each membership, not a
  per-dentist price list. One source: the clinic admin already keeps it, and the
  list, the procedure page and the profile cannot disagree.
- Certificates on the profile are lines of text the doctor writes. The uploaded
  documents stay private: they are for verification.

### Procedure guide texts are reviewed after they are published
- **Decided 2026-12-14.** A procedure page explains the procedure (what it is,
  stages, duration, visits, FAQ) above its dentists. The texts live on
  `Service` in Russian and Kazakh and are edited in Avo. The city price range
  is computed from clinic prices, never typed.
- **Overturned 2026-12-28**: the seeded texts used to show before a dentist
  checked them. A guide is medical information, so it now shows only once
  `guide_reviewed_at` is set; until then it waits in the admin queue and the
  page has the city price range and the dentists. The same rule as a journal
  article.

### A procedure is shown for those who do it
- **Decided 2026-12-28.** Prices belong to clinics, so every dentist of a clinic
  used to appear under every procedure it priced: a search for an implant found
  an orthodontist. A speciality table narrowed it for a day; the owner then
  chose a per-doctor list (below, «Врач сам выбирает свои процедуры»).

### What a request may ask for
- **Decided 2026-12-28.** A new request must be in the future and within
  `SlotFinder::HORIZON_DAYS`. A dentist is booked into their hours at the
  clinic; until the clinic sets them, into the clinic's opening hours, closed
  days included (`ClinicMembership#bookable_hours`). Only when neither is known
  must it be a half hour from 09:00 to 20:00 (what the form offers) on a day the
  dentist is not off and not already booked.
  «Приём состоялся» is refused before the time of the visit. The rule that the
  dentist works at the clinic is asked when a request is made or confirmed, not
  on every save: a dentist taken off the team has their coming visits closed,
  with a message to each patient, and older ones can still be answered.

### The bot speaks the person's language
- **Decided 2026-12-28.** `users.locale` is the language of the page or phone
  the person signed in from, updated by the cabinet pages they open. The islands
  and the app send it as `X-Locale`. Somebody never seen in Kazakh gets
  Russian.

### Active Storage keyed by UUID
- Every model has a UUID key, but Active Storage's tables had integer
  `record_id` and variant ids, so a UUID was cast to its leading digits.
  Attachments of different records collided. It went unnoticed because nothing
  displayed photos until clinical cases.
- Fixed in `20261013170000`. `spec/models/active_storage/attachment_spec.rb`
  keeps it fixed.

### Full i18n keys, not lazy ones
- **Picked**: `t('procedures.show.heading')`, with `Rails/I18nLazyLookup`
  disabled.
- **Why**: a lazy key in a controller depends on the action that calls it, and a
  full key can be grepped and is what `spec/i18n_spec.rb` checks.

### Права на клинику: owners, admins, invitations (Clinic admin rights)
- **Decided 2026-12-16**. Everyone signs in as a patient; registering a
  clinic makes that person its **owner** (`ClinicAdmin#role`). An owner or an
  admin shares an **invitation link** (`ClinicAdminInvitation`, a week long,
  one acceptance, only a SHA-256 digest of its secret stored, shown once);
  the invitee must open it signed in and press «Принять». An invitation may
  name a Telegram @username: then only that account can accept it, and the
  bot sends them the link.
- **Who may do what** lives in one place, `ClinicPolicy`, and every clinic
  action (card, prices, team, inbox, admins; site and app) goes through it:
  owners and admins run the clinic and invite; only an owner takes an admin
  off or makes an admin an owner (that is the ownership transfer); an admin
  may leave; an owner may leave only while another owner stays; nobody takes
  an owner off. The clinic row is locked while removing, so two owners
  leaving at once cannot leave it with none.
- **Recorded**: who granted (`invited_by`, `accepted_at`), who removed and
  when (`removed_by`, `removed_at`; the row stays with status `removed`), who
  revoked an invitation. A live seat is unique per person and clinic (partial
  index); a removed admin invited again gets a new row.
- **An invitation is only as good as its author's seat** (added 2026-12-16,
  security audit): taking an admin off (or their leaving) revokes their open
  invitations, and one whose author no longer runs the clinic cannot be
  accepted (`ClinicAdminInvitation#closed?`). Otherwise a link made beforehand
  let a removed admin straight back in.
- Doctors joining a clinic's team (`ClinicMembership`) give no rights over
  the clinic; the two stay separate. Clinics and doctor profiles keep their
  moderation before going public.
- **Rejected**: letting any admin take off other admins (one rogue admin
  could empty the clinic; the owner can always re-invite, so the narrower
  rule costs little); inviting by @username alone, without a link (a person
  who has never opened the bot cannot be reached, and usernames change); a
  policy gem (one plain class is enough for one resource, and a gem needs
  asking first).

## Operations

### The name: StomDoc
- **Decided 2026-12-14**: the product is called StomDoc ("стоматолог" +
  "doc"), not Dentistry. "Dentistry" is a dictionary word: it cannot be a
  trademark, drowns in search, and is awkward to dictate in Russian or Kazakh.
  StomDoc says what it is in both languages and reads like the doctor-finder
  services people know. stomdoc.kz was free; not bought yet (a .kz site must be
  served from Kazakhstan). The bot is @stomdockz_bot.
- Only what people see changed. The repository, `DentistrySchema` and other
  code names stay: renaming them buys nothing.

### Telegram-only sign-in for the beta
- **Decided 2026-12-14** (with the developer). Everyone — patients, dentists,
  clinic staff, moderators — signs in through the Telegram bot. No phone
  numbers, no one-time codes, no passwords, no SMS provider.
- **Why**: there was no SMS provider, Telegram is near-universal in Kazakhstan,
  and a bot confirmation is free, proves a real person and gives a channel for
  the clinic's notifications at the same time. A Telegram ID is a better trust
  anchor for a beta than an unproved phone.
- **How**: the client makes a token (in the t.me link) and a secret (kept);
  the app, with no secure random source, lets the server make both. The bot
  asks to confirm, showing the device (the browser read from its User-Agent,
  or «Приложение StomDoc, iPhone/Android»: never text the caller wrote, which
  would let a phishing link write its own confirmation); the first poll with
  the right secret gets the session (cookie) or a JWT (app). Booking
  requires an account.
  Staff come in through a week-long invite link from the panel.
- **A lost answer is asked for again** (decided 2026-12-30, as duel does). A
  phone coming back from Telegram can drop the poll's answer, and the person
  then read «время вышло» though they had confirmed. For 60 seconds after the
  first answer the same secret gets the same sign-in: for the app the very
  same token (made from the login's row, nothing extra stored), so it is not a
  second session and one sign-out revokes it; for the site the cookie session
  again. Signing out, on the site or in the app, closes the window for all of
  that account's logins; a refused sign-in never opens one.
- **Kept for later**: `users.phone` is optional, not dropped. At launch a phone
  can come back through the bot's "share contact" button without a migration.
- **Rejected**: one bot shared with other projects — one webhook per bot, and
  patients should hear from "Dentistry".

### The code on the sign-in screen (number matching)
- **Decided 2026-12-30**, as Budget does. The site's sign-in shows two digits
  (`TelegramLogin#code`, an HMAC of the token: nothing stored); the bot offers
  them among two others and «Это не я». A wrong press ends the sign-in. Before,
  getting somebody to press «Подтвердить» on a forwarded link was enough.
  The two others come from the token too, so opening the link again shows the
  same three; a press is taken under the row's lock; a confirmed sign-in that
  nobody collects expires with its ten minutes; the webhook's token and code
  stay out of the log.
- **Telegram opens from a link under the code**, not by itself: on a phone it
  would cover the number before the person read it.
- **The app shows it too, from the next build.** A start says `showsCode`, the
  login screen shows `code` and only then offers to open Telegram. Installed
  builds send nothing and keep the plain button. A caller can leave
  `showsCode` out, so until `TELEGRAM_CODE_REQUIRED=on` the check does not stop
  someone who deliberately imitates an old build. To close it: the new build
  reaches the phones (the server with `showsCode` released first), then the
  variable goes on.


### Hosting in Kazakhstan, shared with duel
- **Decided 2026-10-13**: PS Cloud with Coolify, backups at Hoster.kz,
  `stomdoc.kz`.
- **Beta first, 2026-12-14**: until there is a first real clinic, an ИП, or
  traffic from strangers, the beta runs on the developer's Hetzner server in
  Finland (stomdoc.hokage.dev, closed to search engines), and the privacy policy says so. Any of
  those three moves it to Kazakhstan.
- The reasoning and the hosts turned down are in `docs/implementation_plan.md`
  under "1. Deploy". The layout is in `docs/deployment.md`.
- Deploy waits until the product is ready to show.

### Closed to search engines by default, one switch to open
- **Decided 2026-12-14**: indexing is opt-in. `SEO_INDEXING=on` flips the
  page `noindex`, `robots.txt` and the sitemap together; without it a
  deployment is closed. The old `NOINDEX` worked the other way round, so a
  forgotten variable published a beta or a staging copy; now forgetting keeps
  it private, and the three signals cannot disagree.
- The sitemap lists each address once per language with hreflang alternates
  (`x-default` is Russian). A journal post is written in one language and is
  listed, and canonical, only at that language's address.
- JSON-LD: a dentist is `Dentist` + `Physician`, a clinic `Dentist` +
  `MedicalClinic` with `geo`, both with `medicalSpecialty` Dentistry. Ratings
  appear only with real reviews. Procedure pages carry `MedicalProcedure` and
  `FAQPage`, articles `Article`, the front page `WebSite` with a search
  action. `spec/requests/structured_data_spec.rb` checks every block against
  the schema.org vocabulary offline (`spec/fixtures/schema_org_properties.yml`).
- Titles answer the search in the title: «Лечение кариеса в Алматы — цены от
  15 000 ₸, 12 врачей». A part appears only when it is true; an empty page
  keeps the plain heading.

### One bin/ci, ratchets instead of exclusions
- **Picked**: `config/ci.rb` holds every check; GitHub Actions runs `bin/ci`.
- Old offenses are frozen rather than hidden. RuboCop has `.rubocop_todo.yml`,
  the design tokens have `config/design_token_baseline.yml`. Either may only go
  down.
- **Rejected**: excluding whole directories from RuboCop. That hid 28
  offenses, five of them Russian strings shown to Kazakh users.

## Часы, фото и имя в кабинете (декабрь 2026)

- **Часы приёма задаёт клиника, врач их видит.** Для пилота клиника должна
  вести расписание сама. `docs/surfaces.md` не говорит, что врач правит часы,
  поэтому решает клиника; врач отмечает только выходные.
- **Смена часов не трогает записи.** Те, что не попадают в новые часы,
  перечисляются, и сохранить можно только подтвердив этот список. Отменять за
  клинику нельзя: приём мог быть согласован по телефону.
- **Выходной поверх записей** ведёт себя так же: записи перечисляются, и
  отметить дни можно, только подтвердив список. Сами записи не меняются.
- **«До полуночи»** вводится как «до 00:00» и хранится как 23:59 (в колонке
  времени нет 24:00); последняя получасовка предлагается.
- **Две открытые формы часов**: сохранение из устаревшей формы не проходит;
  введённое остаётся на экране рядом с тем, что сохранено сейчас.
- **Новое имя врача из каталога проверяет модератор**, старое остаётся на сайте.
  Пациенты и ещё не одобренные врачи меняют имя сразу.
- **Фото и логотип клиники публикуются без проверки**, как и остальные правки
  карточки. Очищаются от метаданных.

## Онбординг клиники и врачей (второй QA-прогон, декабрь 2026)

- **Пациентам видны только одобренные клиники.** Неодобренная клиника не
  появляется ни в списках, ни в профиле врача, ни в слотах; врач без одобренной
  клиники не стоит в городском каталоге.
- **Отклонённая клиника видит причину** (модератор пишет её в админке) и
  уходит на проверку снова, когда сохраняет карточку. Правки уже одобренной
  клиники повторно не проверяются (решение владельца).
- **Ссылка для врача ничего не выдаёт сама.** `/account/join/:clinic_id` —
  страница с кнопкой «Отправить запрос»; клиника подтверждает, как и раньше.
  Ссылка с автоматическим вступлением потребовала бы своих сроков и отзыва.
- **Цену приёма врача в клинике задаёт клиника.** «18 000», «18000 ₸» и
  «18000.00» читаются; диапазон, минус, слова и суммы больше 10 млн ₸ — ошибка
  с тем, что было введено.

## Demo data lives behind `DEMO_DATA`, with computed ids (2026-12-28)

The owner made stomdoc.hokage.dev the dev/demo environment; the real product
will run elsewhere. Invented data is filled by a rake task, not by seeds, so a
deploy never creates it. One variable both allows the task and puts the note on
every page, so invented doctors cannot appear without saying they are invented.
The ids of demo records are computed from their number (UUID v5) instead of
marking rows with a column: no schema change for something the real product
never has, and a removal that cannot match a row a person created.

## Врач сам выбирает свои процедуры (декабрь 2026)

- **Список врача, а не его специальности**, решает, где он находится: поиск,
  страницы процедур, «Что беспокоит?», цены в профиле. Отмечать можно что
  угодно, без модерации: врач лучше знает, что делает.
- **Специальности только подсказывают** (`Service::SUGGESTED_FOR`), пока врач
  не подтвердил список. Имплантацию хирургу без специальности «имплантолог»
  заранее не отмечаем.
- **Цена принадлежит клинике.** На странице процедуры врач есть, когда он её
  отметил и в клинике есть на неё цена. Цену без такого врача клиника
  показывает только на своей странице.
- Клиника видит список врача, но не меняет. Случай можно добавить по любой
  процедуре.

## Правки клиники после одобрения не проверяются повторно (декабрь 2026)

Решение владельца: название, описание и фото клиники после одобрения меняются
без повторной модерации. Новое имя врача из каталога по-прежнему проверяется.

## Каталог процедур (декабрь 2026)

- **Список из 44 процедур** (`db/seeds/procedures.rb`) составлен по открытым
  прайсам клиник Алматы и каталогам: оттуда взяты только названия услуг и то,
  как их называют пациенты. Названия на казахском — черновик до вычитки.
- **До работающей базы список доходит миграцией**, один раз: она добавляет
  недостающее и заполняет только пустые поля. Синхронизация при каждом запуске
  возвращала бы то, что владелец удалил в панели.
- **Медицинских текстов у новых процедур нет**: страница без гида показывает
  цену по городу и врачей. Гид пишется и проверяется врачом отдельно.
- **Поиск по бытовым словам** — колонка `services.keywords`, совпадение с
  начала слова и от четырёх букв, чтобы обрывок имени не находил всех. Всё тот
  же ILIKE и регулярное выражение, без поискового движка.
- **У процедуры с одной ценой есть вариант «Стандарт»**, который не пишется:
  форма цен и приложение работают с вариантами.
- **Пульпит, периодонтит и перелечивание без вариантов** (решение владельца):
  клиники считают их по-разному, кто за микроскоп, кто по числу каналов. Цена
  «от — до», разницу клиника пишет пометкой. Прежние варианты пульпита миграция
  складывает в один диапазон и переносит их названия и суммы в пометку.
- **Пометка к цене** — одна строка до 120 знаков, простым текстом; на
  сортировку, фильтры и диапазон по городу не влияет.
- **Снимки и КТ** никому не отмечены заранее: это услуга клиники. Их страницы
  показывают клиники, а не врачей, и клинике не пишут «ни один врач не
  отметил».
- **Седация** тоже никому не отмечена: врач отмечает её сам; пока никто не
  отметил, страница показывает клиники с ценой.

## Demo pictures are generated and committed (2026-12-29)

The owner wanted the demo site to look like a filled one, so portraits, clinic
rooms and logos replace the initials. They are made locally (FLUX.2 klein), show
nobody who exists, and the note on every page says so.

Before/after teeth are the exception: the owner, a dentist, rejected both the
drawings and the generated pairs as unconvincing. Two demo cases show real pairs
from open-access articles (CC BY), each on one demo dentist, with authors,
article, licence and «кадр обрезан» beside the pictures and «не работа этого
врача» in words. The credit is a column on the case (`source_credit`) that only
the demo fill sets, so a dentist's own case cannot carry or lose it. Cropped to
one framing and tooth scale; colours untouched.

They are committed (web sizes, no metadata, under 6 MB) so a fill needs no
generator. A stored demo picture is named after the hash of its file: a repeat
fill replaces what was redrawn and leaves a hand-uploaded picture alone.
