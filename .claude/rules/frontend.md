---
paths:
  - "app/javascript/**"
  - "app/views/**"
  - "app/helpers/**"
---

# Views, islands and the design

## Where a page renders
- Public discovery pages are ERB from Rails. React is left with the islands:
  booking form and dialog, auth dialogs, invite a dentist, ask to join a
  clinic. Do not move a public page into React.
- Behind a login is the site too (ADR 0002): ERB pages in the cabinet
  layout (`CabinetController`, `layouts/cabinet`): a menu on a computer, the
  app's tabs at the bottom on a phone, one list in `CabinetHelper`. Check them
  at 390 and 1280 px. Every screen of the old `/app` web build has its page
  here now, and `/app/*` redirects to it (`AppRedirectsController`).
- Turbo Drive is on for the whole site. A form answers with a redirect (303)
  or with 422 and the form again; an in-place change answers with a Turbo
  Stream. Islands mount on `turbo:load` and unmount before Turbo caches the
  page (`entrypoints/islands.tsx`); a script that runs per page goes there
  too, a listener on `document` is added once.
- Islands load the API client on demand. Keep it off the critical path of a
  public page.
- A slot is a plain link to the profile with the time in the address; the
  booking island intercepts it. It must keep working without JavaScript.

## Design tokens
- Colours come only from the tokens in `design/tokens.json` (generated into
  `app/javascript/app/tokens.css`; edit the JSON, then `node
  scripts/build-tokens.mjs`): `canvas`,
  `surface`, `sand`, `line` (`line-strong`), `ink`, `ink-soft`, `ink-faint`,
  `pine` (`pine-strong`, `pine-tint`), `gold` (`gold-tint`) for ratings, `clay`. A Tailwind palette class (`text-slate-500`, `bg-sky-50`) is
  the old design leaking back. `bin/check-design-tokens` fails on any new one.
- After cleaning old classes out of a file, run `bin/check-design-tokens
  --update` to lower the baseline.
- Borders first; a soft shadow (`shadow-float`, `card-lift`) only for what
  floats or lifts on hover. Rounded (cards `rounded-3xl`, buttons and chips
  `rounded-full`). No gradients except the `skeleton` shimmer. Type carries the
  page: Lora (`font-display`, applied to h1–h3) for headings and names, Manrope
  for the interface. No coloured header bar.
- A person is shown with their photo (`shared/_dentist_photo`), a clinic with
  its logo (`shared/_clinic_logo`); initials only stand in until there is one.
- A number on a public page comes from the database and is hidden when it is
  zero or missing. Never a placeholder figure.
- An empty list or section offers the next step (`shared/_empty_state`).

## Text and numbers
- No string in a view or component: everything goes through `t()` (ERB) or the
  i18n helpers in `shared/lib/i18n` (islands). Both `ru` and `kk` need the key.
- Prices go through the `money` helper, never `number_with_delimiter`.
- Path helpers take named arguments: `dentist_path(id: x)`, never
  `dentist_path(x)`.

## Structure
- FSD layers in use: `app`, `widgets`, `shared`. Add `features` or
  `entities` only when there is enough code to need them.
- GraphQL documents live in `shared/api/*.graphql`; types are generated into
  `shared/api/generated/types.ts`.
- Do not polish the cabinet before the public pages. Public discovery is
  the product.
