# Dentistry Implementation Plan

Status as of 2026-08-30 (second pass). The previous version planned the V1 marketplace build;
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

### 1. Deploy

Nothing runs anywhere. Until it does, the rendering and URL work earns
nothing — a crawler cannot reach localhost — and the operational debt keeps
accumulating out of sight. See `docs/deployment.md` for the image, the
environment variables and what is still missing.

Needs decisions that are not mine: the host (Render is the recommendation),
the domain, an S3-compatible bucket, and an SMS provider.

### 2. Delivery of one-time codes

`Auth::Services::SmsDeliverer` raises in production on purpose, so guest booking
and password reset cannot work until a provider is wired in. That method is now
all that is missing: the send runs in `SmsDeliveryJob` on Solid Queue, retries
three times — inside the code's ten-minute life, so it never delivers a code
that has already expired — and then fails where Sentry can see it.

### 3. Photos

Every card is text. A dental marketplace is judged on faces and on before/after
pictures, and this one has neither: `has_many_attached` is wired for
certificates and portfolio cases, and there is nowhere to put a file. Waits on
the bucket, so it rides with the deploy — but it is the first thing to do once
that exists, ahead of any new feature.

### 4. Supply

No document here says where dentists and clinics come from. A marketplace with
an empty catalogue is indexable nothing, and no amount of engineering fixes
that. Needs an owner, a target number of clinics in the first city, and an
onboarding path that does not assume the clinic understands the product.

### 5. A map, and "near me"

The reference has both. This has a district filter and an address, which is
enough to compare clinics and not enough to answer "which of these is on my way
home". Needs geocoded clinics before it needs a map.

### 6. Mobile client

The blocker is gone: token auth, phone identity and rate limits are in place.
Expo, mirroring the layout of the `duel` project, professional side first — a
patient needs a dentist once a year and will not keep an app for that, while a
clinic that answers slowly breaks the loop. Cheaper first step: notify the
clinic of a new request over WhatsApp or Telegram.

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
