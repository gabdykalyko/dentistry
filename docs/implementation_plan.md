# Dentistry Implementation Plan

Status as of 2026-10-13: hosting and the mobile client decided (see 1 and 6),
product work comes before deploy (see 0), engineering practices planned (see 7).
The rest is as of 2026-08-30 (second pass). The previous version planned the V1 marketplace build;
that work is done, so this one plans what is left. Old versions are in git
history if the reasoning behind a shipped decision is needed.

## Where The Product Stands

The V1 loop from `docs/product_plan.md` works end to end:

- home page search on query + city, with popular specialities and procedures
- dentist results filtered by query, city, specialization and clinic, where the
  query also matches procedure names
- clinics list and a procedures directory
- dentist and clinic profile pages
- dentist and clinic onboarding, dentist-clinic invitations and join requests
- moderation in the Avo panel at /admin, which also manages every other model
- appointment requests from signed-in patients and from guests, the latter
  behind a one-time phone code
- appointment inbox for dentists and clinic admins with whitelisted status
  transitions, and a patient who can call off their own visit
- a time picked from the dentist's published hours at that clinic, not a wish
  sent into the void — free half hours only, taken ones gone, cancelled ones
  back on offer
- reviews and ratings, earned by a completed visit, on dentists and clinics
- price of a visit per dentist per clinic, and sorting by price, rating or
  experience
- district filter, and clinic opening hours with an "open now" filter
- free half hours on the listing card, and a booking dialog behind them: found
  the dentist, picked the time, typed a name and a phone, done
- one city, chosen once in the header; filters behind a single control
- the interface in Russian and Kazakh
- auth for both a browser (cookie session) and an API client (Bearer token),
  and a password reset that runs on an SMS code rather than a mailbox
- one-time codes sent from a background job, so the provider's bad day is not
  the patient's

Every public page is server-rendered HTML with real addresses and pagination.
So the product is no longer short of features, and no longer invisible to a
crawler. What it is short of is everything around it: a place to run, a way to
deliver codes, real content, and the operational parts.

## The Rendering Decision — Settled

Discovery pages are rendered by Rails as HTML; React is left with the account
area and four islands (auth dialogs, booking form, invite a dentist, ask to
join a clinic). The rule that settled it: **a page a stranger has to find
through search is served as HTML by the server; a page behind a login is
rendered by the client, whichever is easier.**

Next.js was rejected. Its one extra benefit over this — a data layer shared
with a future Expo app — is available without it, because the Radix and
Tailwind UI cannot be shared with React Native anyway.

Measured after the move: text visible without running any JavaScript is 935
characters on the home page, 1824 on the dentist list, 791 on a specialisation
landing. All were zero before.

## Remaining Work, In Order

### 0. Now: finding a dentist, and clinical cases

Decided 2026-10-13: the product gets finished locally before anything is paid
for or hosted. The two priorities, with what to take from other platforms in
`docs/market_research.md`:

1. **Done 2026-10-13. The procedure page became one list of dentists.** Each card is the full
   listing card (rating, clinic and address, free times) showing the price of
   *that* procedure instead of the visit price, sortable by price, rating and
   experience. The separate clinics-and-prices column goes: the clinic stays
   inside the card as "where", the way doq.kz does it.
2. **Done 2026-10-13. Problem-first entry points** on the home page, "Что
   беспокоит?": eight problems (`HomeController::PROBLEMS`). Each goes to a
   procedure page when the catalogue has the procedure, otherwise to the
   speciality that treats it, and is hidden when neither exists. Adding
   "Профессиональная чистка" to the catalogue is enough to move "Почистить
   зубы" from periodontists to that procedure page.
3. **Clinical cases with photos.** Step 1 done 2026-10-13: dentists upload
   cases at `/account/cases`, with photos by stage and view, consent,
   moderation until trusted, metadata stripped, and rules at `/cases/rules`
   (see `docs/decisions.md`). Step 2 done the same day: the profile compares the
   same view before and after side by side, with stages as a strip and
   procedure chips that work without JavaScript; every card carries the count,
   linking there. A "Работы врачей" block on the procedure page was tried and
   removed: a case belongs to its dentist, and lists stay lists. Step 3 done:
   "Сообщить о нарушении" under every case, no account needed, rate-limited;
   privacy reasons hide the case at once, reports queue in Avo. The original
   notes:
   - a before/after pair is the unit, tagged with a procedure, the number of
     visits and a price band;
   - a case shows on the profile, on its procedure page, and on the card as a
     count;
   - a dentist adds cases from the account area, not only through Avo;
   - patient consent is recorded per case, and withdrawing it hides the case;
   - EXIF/GPS is stripped on upload;
   - photos sit on local disk in development; the bucket only matters at
     deploy;
   - before launch, check the Kazakh advertising law on showing treatment
     results.
4. Cheap trust signals:
   - "Документы проверены" (done 2026-10-13): an Avo action on the dentist
     profile, kept with who set it and when, shown on the card and the profile;
   - tags in reviews (done 2026-10-13): six fixed tags a reviewer can tick, the
     profile summing them up as "Пациенты отмечают: …";
   - a "why these reviews can be trusted" box (done 2026-10-13): on every
     profile's reviews, with the date of the latest one.
5. Redesign stage 2 (2026-12-14), for the Almaty market:
   - «Написать в WhatsApp» for clinics and dentists with a number, beside
     the Telegram booking, never instead of it;
   - the profile shows education, certificates, languages, «Принимает детей»
     and a price table from the clinics' prices;
   - the procedure page opens with a guide (what it is, stages, duration,
     visits, the city's price range, FAQ). Seed texts for three procedures
     wait for a dentist's check in the admin queue;
   - «Заявка отправлена» after booking, and a status timeline in «Мои записи»;
   - journal covers, with a drawn fallback.
   Left for the owner: run `bin/rails procedures:guides` after deploy, set
   `SUPPORT_WHATSAPP`, and have a dentist read the guide texts.

### 1. Deploy

Nothing runs anywhere. Until it does, the rendering and URL work earns
nothing — a crawler cannot reach localhost — and the operational debt keeps
accumulating out of sight. See `docs/deployment.md` for the image, the
environment variables and what is still missing.

Decided 2026-10-13, for this project and `duel` together:

- **Host: PS Cloud** (ps.kz), one server in Kazakhstan running both projects,
  deployed with **Coolify** on top of it — push to deploy, SSL, logs and
  database backups behind a dashboard, which is what made Render attractive.
- **Domain: `dentistry.kz`**, bought at Hoster.kz. DNS stays there and points
  straight at the server.
- **Backups go to a second provider** — Hoster.kz, where the account already
  exists. A backup on the same provider as the database dies in the same
  outage.
- **Photos go to PS Cloud's S3-compatible storage**, through the existing
  `S3_ENDPOINT` variable.

Why not Render, which was the recommendation here before:

- Kazakhstan's personal-data law requires the database holding citizens'
  personal data to be in the country, and an appointment with a dentist is
  close to medical data. The exact current wording of article 12 has not been
  checked and needs a lawyer, but no reading of it makes Frankfurt safe.
- A `.kz` domain is understood to require hosting in Kazakhstan as well. Ask
  Hoster.kz to confirm. If it holds, it also rules out putting Cloudflare's
  proxy in front.
- App abroad with the database in Kazakhstan is not a way round it: every query
  would cross Frankfurt–Almaty, and a list page makes about ten.
- Render's free plan sleeps, deletes its database after 30 days and has no
  worker. A paid demo nobody uses was not worth setting up twice.

Why not the other local options: Yandex Cloud's Kazakhstan region and the
Russian-owned VPS hosts with Almaty data centres (Timeweb, RuVDS) depend on
infrastructure in Russia. That dependency was showing as outages at the time of
the decision.

Still to ask PS Cloud: whether managed PostgreSQL exists and what it costs. If
it does not, Postgres runs in Coolify on the same server. The backups to
Hoster.kz are then the only copy that is not on that one machine. Sizing for
both projects: about 4 vCPU and 8 GB.

### 2. Delivery of one-time codes — superseded

2026-12-14: the beta signs everyone in through the Telegram bot and sends every
notification through it too, so there are no codes and no SMS provider to wire
(`docs/decisions.md`, "Telegram-only sign-in for the beta"). Revisit only if the
launch brings phone numbers back, and then through the bot's "share contact"
button before an SMS provider.

### 3. Photos

Every card is text. A dental marketplace is judged on faces and on before/after
pictures, and this one has neither: `has_many_attached` is wired for
certificates and portfolio cases, and there is nowhere to put a file. Waits on
the bucket, so it rides with the deploy — but it is the first thing to do once
that exists, ahead of any new feature.

### 4. Supply

A marketplace with an empty catalogue is indexable nothing, and no amount of
engineering fixes that. The plan is in `docs/supply.md` (Russian, 2026-10-20):
20–30 clinics and 60–100 dentists in Almaty before a public launch, small
owner-run clinics and dentists who already post their work first, founder-led
for the first ten, "we fill it in for you" rather than forms. Its development
tasks: a "Для клиник" page, onboarding a clinic from Avo end to end, and
photos (with the bucket).

### 5. A map, and "near me"

The reference has both. This has a district filter and an address, which is
enough to compare clinics and not enough to answer "which of these is on my way
home". Needs geocoded clinics before it needs a map.

- **Step 1, done 2026-10-14: "Рядом".** Clinics have coordinates (pasted from
  2GIS into one field in Avo). With a point (`?near=`, from the browser's or
  the phone's location, rounded to ~100 m and never stored) the dentist list,
  the procedure page and the app's search put the nearest first and say how
  far on each card. Every card links its clinic to 2GIS. Plain decimals and a
  great-circle formula in SQL (`GeoPoint`, `Dentists::Services::Nearby`), no
  PostGIS.
- **Step 2, done 2026-10-14: a map.** "Показать на карте" among the list's
  filter chips (dentists and procedure pages) opens the page's clinics with
  "Вы здесь"; a clinic's own page shows its map and "Открыть в 2ГИС". Leaflet
  with OpenStreetMap tiles, muted to the palette, loaded only when a page has
  a map (`widgets/ClinicMap`). The app links each clinic to 2GIS instead of
  embedding a map; an in-app map waits for a reason.
- **Before traffic grows:** OpenStreetMap's own tile servers are for light
  use. Move `TILES` in `widgets/ClinicMap.tsx` to a provider with a key
  (MapTiler, Stadia, or 2GIS) — one line and an attribution.
- Left for real data: clinics need their coordinates filled in, or they sort
  last and have no distance.

### 5a. Booking further ahead (done 2026-10-14)

A card showed the next four days and nothing else, so "next week" or "in a
month" meant leaving the list. Taken from doq.kz and improved on: arrows on
the card page four days at a time, a date field jumps straight to a day (doq
makes you click the arrow eight times for a month), "Показать ещё" opens the
rest of a day's times, and a list filtered to a date starts every card on it.
Paging fetches the same partial from `SlotsController`, so a paged time books
exactly like the first. In the app, a dentist's page gets "Другие даты".

The horizon went from 30 to 60 days the same day (a busy dentist's next month
can be full; "after payday" is four to eight weeks out), and with it a
reminder the day before a confirmed visit: SMS with the time and address,
and a detail-free push for app users (`AppointmentReminderJob`, every 15
minutes). It sends nothing real until there is an SMS provider. Per-clinic
horizons can come when real clinics ask for them.

### 6. Mobile client

**Expo SDK 58** since 2026-10-29: merged once Expo Go on the App Store
supported it (the developer tests on an iPhone). Development builds made
before that need making anew (expo-dev-client's launch URL changed).

The blocker is gone: token auth, phone identity and rate limits are in place.
Expo, mirroring the layout of the `duel` project.

Decided 2026-10-13: **one app for every role.** Patients, dentists and clinic
admins all sign in with a phone code and see the parts their account carries.
This is the one-account rule from `CLAUDE.md`, applied to the phone.

The earlier plan wanted a professional-only app, because a patient needs a
dentist once a year. Its cheaper first step was Telegram notifications, which
were dropped: not everyone uses Telegram, and the clinic and the patient
already get an SMS from `AppointmentNotificationJob`. What the app adds is free
push alongside that SMS, and an inbox the clinic carries in its pocket.

Order inside the app: the professional side first, because a clinic that
answers slowly breaks the loop and patients arrive through search on the web
anyway. The patient side follows in the same app.

Needs, on top of the screens:

- device push tokens on the server, and Expo push sent from the same job that
  sends the SMS now, with SMS kept as the fallback for people without the app
- the account area in Kazakh — on the web it was left Russian-only because it
  sits behind a login, which does not hold for an app in the stores. Done in
  the app (2026-12-14): the doctor's profile, the clinics, their prices and
  team are app screens in Russian and Kazakh (`mobile/src/app/doctor.tsx`,
  `mobile/src/app/clinics/`); on the web the same pages are the site's
  cabinet (ADR 0002)
- one Apple developer account ($99 a year) and one Google Play account ($25
  once), shared with `duel`

**Architecture, decided 2026-10-13** (reasons in `docs/decisions.md`):
- The Rails site stays as it is.
- An Expo app lives in this repo as `mobile/` and talks to the same GraphQL
  API with a Bearer token.
- Shared: the generated types, the ru/kk strings, the colour tokens and the
  format rules. Screens are not shared.
- Hotwire Native and a single react-native-web codebase were turned down.

**Step 1 done 2026-10-13**: `mobile/` on Expo SDK 57 (58 since the upgrade
below) with expo-router. A
dentist or clinic admin signs in with a password (Bearer token in
expo-secure-store) and sees incoming requests, pending first. They open one,
call the patient, and confirm, reject, cancel or mark it done; the server's
transition table decides what is allowed. Typed against the same schema, in
Russian and Kazakh by device language, in the site's colours. CI runs tsc,
codegen drift and expo-doctor, and bundles build for iOS and Android. Not yet
run on a device. Next: push notifications for a new request, then sign-in by
code, then the patient side.

**Step 2 done 2026-10-14: push for a new request.**
- A new request is pushed to the dentist's and the clinic admins' phones via
  Expo's Push Service, next to the SMS but in its own job. The message carries
  the time and the clinic, never the patient; a tap opens the request, even
  from a cold start.
- Phones register their token after sign-in, in their language, and drop it on
  sign-out. Tokens Expo calls DeviceNotRegistered are deleted.
- The EAS project is `@gabdykalyk/dentistry`; `eas.json` has the development,
  preview and production profiles, with remote, auto-incremented build numbers.
- Seeing a push on a phone needs a development build: Android has had no push
  in Expo Go since SDK 53 and needs FCM credentials; iOS needs a paid Apple
  Developer account. Not yet seen on a device.

**Patient side, step 4 done 2026-10-14: "Мои записи" — cancel, and review.**
- A patient cancels an upcoming visit (the one move UpdateStatusMutation
  allows them), after a confirmation.
- After a completed visit, they leave a review of the dentist or the clinic:
  stars, the site's six tags, and text.
- Reviews go through a new `createReview` mutation with the site's rules: their
  own completed visit, once, known tags only.

With this the patient side covers the loop: find, book, cancel, review.
What is left in the app is release work (section 6 checklist) and the polish
a real device will show.

**Patient side, step 3 done 2026-10-14: booking from a tapped time.**
- A time on a card or on the profile opens the booking sheet.
- A signed-in patient confirms. A guest gives a name, proves the phone with a
  code, and books.
- For an API client that booked without signing in, `createAppointmentRequest`
  now returns a token for the patient account the booking created or found.
  The phone was just proved with the code the request consumed, the same proof
  signing in by code asks for, so the app lands signed in on "Мои записи".
- Checked end to end on the running server.

**Patient side, step 2 done 2026-10-14: the dentist's profile in the app.**
- A card opens the profile: specialities and experience, rating, the
  documents badge and the bio.
- Each clinic shows the visit price and the week's free times.
- Published cases compare the same view before and after side by side, with
  the stages as a strip; a tap opens the large photo.
- Reviews come with "Пациенты отмечают" and the line on how they are earned.
- It comes from a public `dentistDetail` query. Photo URLs are absolute,
  because the app has no page to resolve a relative one against.

**Patient side, step 1 done 2026-10-14: tabs and search.**
- The app opens on "Поиск" with no account: the same "Что беспокоит?"
  problems as the site, text search, and sorting.
- Cards show rating, reviews, documents, cases, the price of the visit or of
  the procedure, the clinic and the next free times.
- They come from a public `dentistCards` query backed by
  `Dentists::Services::Listing`: the site's rules, in a fixed number of queries
  per page. Since the same day the site's dentist list and procedure page
  use `Listing` too, so the two cannot drift.
- Tabs: Поиск, Мои записи, Заявки (dentists and clinic admins only), Профиль.
  Sign-in became a modal, asked for when needed.
- Next: the dentist's profile in the app, then booking from a slot.

**Step 7 done 2026-10-14: "Профиль" — how patients see the dentist.** Rating,
reviews count, "Пациенты отмечают", recent reviews, the documents badge, and
the dentist's own cases with their moderation status, from a private
`myDentistOverview` query (pending and rejected cases are nobody else's
business). Sign-out moved here from the inbox header.

With this the professional side covers a dentist's day: answer requests, mark
days off, publish cases, see how patients see them. Next is the patient side.

**Step 6 done 2026-10-14: a clinic admin filters the inbox by dentist.** The
server already gave admins every request at their clinics; the app adds
dentist chips once more than one dentist appears.

**Step 5 done 2026-10-14: the dentist's schedule.**
- The app shows the hours kept at each clinic and lets the dentist mark days
  off (`DayOff`, across all clinics, at most 90 days at a time).
- Days off drop out of the free times in both SlotFinder and SlotBoard
  (still a fixed two queries per page), so the site stops offering them and
  the appointment's own time check refuses them.
- Requests already made for those days stay for the clinic to answer.
- Editing the hours themselves stays with the clinic, for now.

**Step 4 done 2026-10-14: clinical cases from the phone's camera.**
- From the inbox, "+ Работа": shoot or pick photos, set stage and view on each,
  then procedure, title, visits and consent.
- Photos are shrunk on the phone to 2400px before upload, then cleaned on the
  server as from the web.
- Sent to `POST /api/cases`; see `docs/decisions.md`.

**Step 3 done 2026-10-14: sign-in by code in the app**, the default, with the
password a tab away. A public `codeChannel` query tells the app whether the
code went to Telegram or by SMS.

The first run on a real phone, the same day, found that no API client could
ever sign in: CSRF was skipped only for Bearer requests, and signing in is how
you get the bearer. Fixed with an `X-Dentistry-Client` header.

Release checklist to build in from the first commit:
- EAS profiles for development, preview and production; `appVersionSource:
  remote` with auto-incremented build numbers.
- EAS Update with fingerprint runtime versions; a preview channel first, staged
  rollouts after.
- A minimum-supported-version gate served by the API: a soft prompt by default,
  a hard block only for breaking changes, and the app keeps working if the
  check itself fails.
- Sentry for React Native, with source maps.
- Universal links and app links served from Rails, so a slot link on the web
  opens the app.
- A `push_devices` table: unique token, deleted on logout, dead tokens pruned.
  Pushes carry no patient or medical detail — "new request", and the app
  fetches the rest.
- The JWT in `expo-secure-store`.
- Maestro flows for sign-in, the inbox and photo upload.
- Photos resized on the device and uploaded straight to the bucket (Active
  Storage direct upload).

### 7. Engineering practices

Distilled from the developer's other projects and from large public ones
(Basecamp's Fizzy, Discourse, Mastodon, PostHog, Expo, Doctolib). The rule for
taking anything: it has to pay for itself for one developer.

- **Stage 1, done 2026-10-13: automatic checks.**
  - One `bin/ci` (`config/ci.rb`) that GitHub Actions also runs.
  - bundler-audit, npm audit on production dependencies, Brakeman.
  - gitleaks over the whole history.
  - Weekly grouped Dependabot.
  - RuboCop back on the controllers, GraphQL types and initializers, with
    `.rubocop_todo.yml` instead of exclusions.
  - `bin/check-design-tokens` as a ratchet on the old palette.
  - A Claude Code hook that autocorrects edited Ruby.
- **Stage 2, done 2026-10-13: agent docs.**
  - `CLAUDE.md` from 476 lines to under 200: invariants, boundaries,
    verification, where things live.
  - The reasons moved to `docs/decisions.md`.
  - Path-scoped rules in `.claude/rules/`.
- **Stage 3: tests, mostly done 2026-10-14.**
  - Done: a query-count spec for the dentist list on the site and in the
    app's `dentistCards` (`spec/requests/listing_queries_spec.rb`), next to
    the existing ones for `SlotBoard` and the procedure page.
  - Done: every operation the web islands and the app ship is validated
    against the schema and its depth and complexity limits
    (`spec/requests/graphql/client_documents_spec.rb`).
  - Done: `factory_bot_rails` removed — nothing used it; specs build records
    with plain `create!`.
  - Done: Maestro flows for the app in `mobile/.maestro/` (need a development
    build to run).
  - Left: about five system tests (search, booking, inbox) with an axe
    accessibility check. Needs capybara, a headless browser driver and
    axe-core-rspec — new gems, so it waits for a yes.
- **Stage 4, before deploy, mostly done 2026-10-14.**
  - Done: runbooks in `docs/runbooks.md` (site down, codes not arriving, roll
    back a deploy, restore a backup, a leaked secret, spam).
  - Done: the worker's heartbeat (`WorkerHeartbeatJob` to `HEARTBEAT_URL`) and
    the nightly delete of old one-time-code rows, as Solid Queue recurring
    tasks. The checkers themselves are picked at deploy.
  - Done: Sentry releases are the commit the image was built from.
  - Done along the way: the image did not build at all (`npx` was missing for
    vite_ruby); fixed and run against an empty database.
  - Done: `strong_migrations` (approved 2026-10-14). A migration that would
    lock a busy table or break the running code stops with the safe recipe;
    migrations wait at most ten seconds for a lock.
- **Stage 5: the Expo app foundation**, per the checklist in section 6.
- **Analytics, done 2026-10-14**: the funnel `search → slot_opened → code_sent →
  request_created → request_answered` in our own table (`AnalyticsEvent`), a
  closed vocabulary that raises on an unknown event or property, and nothing
  that identifies a person. Server steps are tracked where they happen; the
  one client step comes through `POST /events`. The admin home shows the last
  week. An outside tool can come later; the vocabulary is what it would get.
- **Security audit of auth and roles, fixed 2026-12-16.** Left open on
  purpose:
  - rate-limit counters are in a per-process `:memory_store`; a second Puma
    process or container needs `solid_cache` first (docs/deployment.md);
  - the JWT lives 30 days with no refresh token; the app's sign-out revokes
    it, a shorter life needs refresh first;
  - deleting an account is not confirmed in Telegram;
  - an Expo push token moves to whoever registers it last: it is a device
    secret the API never returns, and a phone that changes hands must be able
    to move it.

The old palette is gone from every public island (2026-10-14: the booking
form and dialog, the sign-in, registration and reset dialogs, invite and
join), and from the account area (`AccountPage`) the same day, so the
baseline in `config/design_token_baseline.yml` is empty.

### 8. The informal side: "Журнал" (secondary, after the app)

Every local platform is a dry catalogue. The user wants a human voice, and it
pays for itself twice: patients search for symptoms far more than for
"стоматолог Алматы", and articles signed by the platform's dentists give them a
reason to join. Decided 2026-10-13, built after the Expo foundation:

- **`/journal`**, server-rendered for search, in both languages (Kazakh pages
  fall back to Russian posts, marked as such).
- **Articles on conditions and treatment.**
  - Claude drafts them in plain language; a dentist checks each one and is
    named on it ("Проверено врачом").
  - Every article carries "не заменяет консультацию врача", because medical
    information is regulated.
  - Each ends with "Кто это лечит в Алматы": cards of dentists of the matching
    speciality, linked through a specialization or procedure.
  - The platform's dentists can later publish their own, through moderation.
- **"Что нового"**: informal notes on what changed, in the developer's voice.
- **"Знаете ли вы?"**: short facts, also shown on the home page. Like the
  articles, they are checked by a dentist.
- **"Написать разработчику"**: a link to the developer's Telegram, taken from
  configuration and hidden when unset.
- **"Предложить врача или клинику"**: "know a good dentist who is not here?",
  saved for staff in Avo. It doubles as a supply channel.
- **Part 1 done 2026-10-14**:
  - `/journal`, with articles, "Знаете ли вы?" and "Что нового";
  - an article page with the reviewing dentist, the disclaimer and "Кто это
    лечит в Алматы" from `Listing`;
  - Posts edited in Avo with Action Text;
  - the sitemap with `lastmod`.
  
  Part 2 done the same day:
  - a fact on the home page;
  - "Написать разработчику" from `DEVELOPER_TELEGRAM_URL`, hidden when unset;
  - "Предложить врача или клинику" (`/suggest`, no account, rate-limited),
    queued for staff in Avo.

  Part 3 done the same day, the first drafts in `db/seeds/journal.rb`:
  - three articles (caries, pulpitis, bleeding gums), each linked to its
    speciality and procedure;
  - five facts;
  - a hello note.
  
  They are written plainly, with no treatment schemes or doses. Development
  publishes them under a seeded dentist; in production a real dentist reads
  each one and is named as reviewer before it goes live. Kazakh versions are
  still to write.
- **How to build it.**
  - One `Post` model with a kind (article, news, fact), a draft/published
    status, and the reviewing dentist.
  - Bodies in Action Text: built into Rails, edited in Avo, no new gem. Its
    tables must use UUID `record_id`, like Active Storage.
  - Published posts go into the sitemap, with Article / MedicalWebPage
    structured data and `reviewedBy`.

### Done since this file was last written

Answering the outside audit (`docs/audit-2026-08-30.md`):

- the clinic is told about a new request and the patient about the answer, over
  SMS from a job — the loop the audit called "records an intention but delivers
  it to nobody"
- registration proves the phone with a one-time code, so an account cannot exist
  on a number nobody answered, and booking can go on trusting a signed-in patient
- a partial unique index makes two live appointments on one half hour impossible;
  the conflict comes back as an ordinary `SLOT_UNAVAILABLE`
- `msgpack` and `bcrypt` updated past their advisories; `bundler-audit` is clean
- email is optional everywhere it is optional in the database, and the
  registration form no longer promises a recovery route that does not exist
- every dialog label points at its input, and the close button speaks the page's
  language
- the islands are bilingual too — the header, both booking surfaces and every
  auth dialog. The account area is still Russian only: it is behind a login and
  professional.

- the visual language rebuilt away from the reference: warm minimalism, named
  colour tokens, borders instead of shadows, no coloured header bar
- the header stripped to city, language and a way in; the catalogue links and
  everything addressed to clinics moved to the footer
- the city turned from a filter into a decision made once and remembered, with
  a 404 for a city nobody practises in instead of a quiet fallback
- free half hours on the listing card, `SlotBoard` computing a whole page in two
  queries where the per-dentist finder would have taken hundreds
- a booking dialog opened by a slot, with the slot links still working as plain
  links when JavaScript has not arrived
- filters behind one control, plus "today" and "tomorrow" chips
- Russian and Kazakh across every public page, Kazakh under /kk, `hreflang` in
  the layout, and a spec that fails when a key is missing from either
- booking creates a patient from the phone instead of a guest row, and that
  patient signs in with an SMS code

- background jobs: Solid Queue on the application's own database, with the SMS
  send moved off the request
- password reset by a one-time code to the phone; Devise's `:recoverable` and
  its two dead columns are gone
- error tracking wired behind `SENTRY_DSN`, silent without one, and scrubbing
  job arguments so a one-time code never reaches a third party
- `max_depth` and `max_complexity` on the public GraphQL endpoint, and the dead
  Relay `node`/`nodes` scaffolding — which answered every call with a 500 —
  removed
- the API client off the critical path of public pages: the auth dialogs and the
  three data islands are loaded on demand, which took the JavaScript a public
  page downloads from about 150 kB gzipped to about 73 kB
- one duplicate `COUNT` per list page removed; `paginate` publishes the count it
  already had instead of every controller running the filter a second time
- `factory_bot_rails` and `dotenv-rails` moved out of the default Gemfile group,
  where they were being installed into production
- URL structure with landing pages, slugs, server-rendered metadata, sitemap
- launch SEO, closed until `SEO_INDEXING=on`: sitemap in both languages with
  hreflang, robots.txt, JSON-LD for dentists, clinics, procedures, articles
  and the front page, Almaty-intent titles, Open Graph and Twitter cards
  (2026-12-14)
- react-router, then Rails rendering for every public page
- CI on GitHub Actions for this project and for `duel`
- moderation moved to Avo, along with an admin panel for every model
- pagination on the dentist, clinic and procedure lists
- the app made deployable: the image builds a frontend now, secrets come from
  the environment, storage can move to a bucket with one variable
- reviews and ratings, earned by a completed appointment
- the price of a visit, and sorting by price, rating or experience
- a time picked from the dentist's actual hours, with the slot released again
  when anyone cancels
- district filter, clinic opening hours, and an "open now" filter
- the app moved to Almaty time — it had been serving a Kazakh product in UTC,
  so every hour anyone saw was five off

## Not In Scope

- live calendar scheduling
- payments
- map-first exploration
- ranking models
- verified review mechanics
- separate auth systems per role
