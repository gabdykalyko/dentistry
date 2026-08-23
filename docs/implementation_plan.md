# Dentistry Implementation Plan

Status as of 2026-08-23. The previous version of this file planned the V1
marketplace build; that work is done, so this one plans what is left. The old
plan is in git history if the reasoning behind a shipped decision is needed.

## Where The Product Stands

The V1 loop from `docs/product_plan.md` works end to end:

- home page search on query + city, with popular specialities and procedures
- dentist results filtered by query, city, specialization and clinic, where the
  query also matches procedure names
- clinics list and a procedures directory
- dentist and clinic profile pages
- dentist and clinic onboarding, dentist-clinic invitations and join requests
- moderation for dentist profiles and clinics
- appointment requests from signed-in patients and from guests, the latter
  behind a one-time phone code
- appointment inbox for dentists and clinic admins with whitelisted status
  transitions
- auth for both a browser (cookie session) and an API client (Bearer token)

So the product is no longer short of features for a first version. What it is
short of is everything around them: discoverability, real content, delivery,
and the operational parts.

## The One Architectural Decision Still Open

**How discovery pages get rendered.**

Today every page is client-rendered from a single `pages#home` action. The
layout ships one `<title>Dentistry</title>`, there are no per-page meta tags,
no sitemap, and `robots.txt` is the default stub. Navigation is a hand-rolled
`window.location.pathname` match in `App.tsx`, so every click is a full page
load.

Marketplace discovery lives on organic search. As it stands, no dentist
profile, clinic profile or procedure page exists as far as a crawler is
concerned, which removes the main acquisition channel for a product whose
entire value is being found.

Options, cheapest first:

1. per-page `<title>` and meta tags from Rails, plus a sitemap. Improves
   almost nothing for content that only exists after JS runs, but it is a day
   of work and it is not wrong.
2. render the discovery pages (dentist list, dentist profile, clinic profile,
   procedures) server-side in ERB and keep React for the interactive parts —
   booking, account, moderation. Keeps one deployable, no JS backend.
3. move the web client to Next.js with Rails as a GraphQL backend. Most work,
   best result for SEO, and it also gives a mobile client a shared data layer
   in one monorepo.

This decision also fixes the repo shape for the mobile app, so it should come
before that work starts. Adopt a router (react-router) as part of whichever
option wins.

## Remaining Work, In Order

### 1. Rendering and SEO

Pick one of the options above. Add react-router so navigation stops reloading
the page. Add a sitemap and a real `robots.txt`.

### 2. Supply

No planning document says where dentists and clinics come from. A marketplace
with no supply is a directory of nothing, and this is the most likely reason
for the product to fail regardless of code quality. Needs an owner, a target
number of clinics per city, and an onboarding path that does not require the
clinic to understand the product.

### 3. Delivery of one-time codes

`Auth::Services::SmsDeliverer` logs the code in development and raises in
production on purpose. Plug in a provider (Mobizon and SMSC are the usual
choices for KZ; WhatsApp is how clinics already talk to patients) before any
launch.

### 4. Pagination

Every list resolver returns the full result set. Fine for seeds, wrong for a
city's worth of dentists. Add limit/offset or connections to the dentist,
clinic and service lists, and surface it in the UI.

### 5. Trust layer

Reviews and portfolio/cases. `DentistCase` and the attached certificates exist
in the database and are not exposed in GraphQL at all. Reviews have no model
yet — the association that pretended otherwise was removed. This is what makes
a profile persuasive, so it matters, but only once people are arriving.

### 6. Operations

- CI: there is no `.github/` at all. Run rubocop, rspec, zeitwerk:check and
  tsc on every push.
- Deployment: a Dockerfile exists, nothing else. No host, no secrets story, no
  backups.
- Error tracking and uptime monitoring.

### 7. Mobile client

The blocker is gone: token auth, phone-based identity and rate limits are in
place. Expo, mirroring the layout of the `duel` project. Start with the
professional side (login, appointment inbox, status changes, push) rather than
the patient side — a patient needs a dentist once a year and will not keep an
app for it, while a clinic that answers requests slowly kills the loop.

Before that: a notification channel for new requests. WhatsApp or Telegram to
the clinic is days of work against months for an app, and it solves the same
problem.

## Not In Scope

- live calendar scheduling
- payments
- map-first exploration
- ranking models
- verified review mechanics
- separate auth systems per role
