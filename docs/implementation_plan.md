# Dentistry Implementation Plan

Status as of 2026-08-26. The previous version planned the V1 marketplace build;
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
- auth for both a browser (cookie session) and an API client (Bearer token)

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

`Auth::Services::SmsDeliverer` raises in production on purpose, so guest
booking cannot work until a provider is wired in. It should move into a
background job at the same time: the send currently happens inside the
mutation, so a slow provider slows every booking. There are no jobs in the app
yet.

### 3. Password reset

Devise's `:recoverable` is on but nothing delivers mail, so "forgot password"
fails. Email is optional in this product — people sign in with a phone — so
the honest fix is a reset by SMS code rather than an email provider.

### 4. Supply

No document here says where dentists and clinics come from. A marketplace with
an empty catalogue is indexable nothing, and no amount of engineering fixes
that. Needs an owner, a target number of clinics in the first city, and an
onboarding path that does not assume the clinic understands the product.

### 5. Portfolio

Reviews shipped. What is left of the trust layer is the portfolio: `dentist_cases`
and the attached certificates exist in the database and are exposed nowhere.
Cases with text can ship immediately; anything with a photo waits for a bucket,
because uploads to a container disk vanish on the next deploy.

### 6. Weight of the public pages

The islands entrypoint is small but shares a 480 kB chunk with the account
app, because the auth dialogs go through RTK Query. Loading them on first
click instead would make public pages nearly JavaScript-free. The HTML is
already complete, so this is about weight, not function.

### 7. Mobile client

The blocker is gone: token auth, phone identity and rate limits are in place.
Expo, mirroring the layout of the `duel` project, professional side first — a
patient needs a dentist once a year and will not keep an app for that, while a
clinic that answers slowly breaks the loop. Cheaper first step: notify the
clinic of a new request over WhatsApp or Telegram.

### Done since this file was last written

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
