# Dentistry Implementation Plan

## Goal

Turn the product direction into a practical build order for this codebase.

This plan assumes:
- we keep one account system
- public discovery stays the main product surface
- appointments remain request-based in V1
- the first appointment request can be created without mandatory login

## Current Project Fit

The project already has strong foundations for this direction:
- authentication with one `User`
- public dentist list page
- public dentist profile page
- public clinic profile page
- dentist ownership flow
- clinic ownership flow
- dentist-clinic membership flows
- moderation for dentists and clinics
- appointment request creation
- patient appointment list

This means the main work is no longer "invent the architecture".
The main work is:
- reshape discovery around `query + city`
- improve result cards for booking decisions
- complete the professional-side appointment workflow
- remove unnecessary auth friction from the booking entry point

## Product Gap Summary

### Already aligned with the target MVP

- one account model
- request-based appointments
- dentist and clinic onboarding foundations
- moderation layer
- public profiles

### Main gaps

- homepage is specialization-only, not intent + city
- search does not yet support procedure / doctor / clinic intent well
- city is optional instead of central
- dentist cards are still profile-oriented, not booking-oriented
- clinics and procedures browse flows are missing as product surfaces
- no professional appointment inbox/status workflow yet
- clinic and service pricing are not surfaced as clearly as they should be
- appointment requests currently require authentication in the UI

## Delivery Order

### Milestone 1: Search-Led Home Page

Outcome:
- user starts from intent and city

Frontend:
- replace the current single specialization selector with:
  - query input
  - city selector
  - strong primary CTA
- add quick links for dentists, clinics, and procedures
- add a small trust section and professional CTA block

Backend / GraphQL:
- expose data needed for search suggestions if necessary
- keep this simple at first if full autocomplete is too expensive

Notes:
- first version can use a basic text input without smart suggestions
- city should be required or strongly defaulted

### Milestone 2: Better Doctor Results

Outcome:
- user can compare doctors quickly and act

Frontend:
- keep doctors as the default result mode
- show filters for:
  - city
  - specialization
  - clinic
- redesign dentist cards to show:
  - name
  - specialization
  - experience
  - clinic
  - city/address snippet
  - price from
  - booking CTA

Backend / GraphQL:
- support query-based filtering across:
  - dentist name
  - clinic name
  - specialization
  - service/procedure name later

Notes:
- no advanced ranking needed yet
- no complex map UX needed yet

### Milestone 3: Clinics And Procedures Discovery

Outcome:
- users can browse the marketplace by clinic or procedure, not only by doctor

Frontend:
- add clinic results page
- add procedures browse page
- keep city context visible on both pages

Backend / GraphQL:
- add or confirm the queries needed for clinic listing
- expose procedure/service category data in a browseable shape

Notes:
- procedures page can start as a simple categorized directory
- it does not need advanced filtering in the first release

### Milestone 4: Doctor and Clinic Profile Tightening

Outcome:
- profile pages support booking decisions better

Frontend:
- doctor profile should emphasize:
  - specializations
  - experience
  - available clinics
  - appointment request form
- clinic profile should emphasize:
  - contacts
  - services
  - active dentists

Backend / GraphQL:
- add any missing summary fields needed for display
- surface service pricing more clearly where available

### Milestone 5: Guest Appointment Requests

Outcome:
- users can create an appointment request without logging in first

Backend / GraphQL:
- add a guest-friendly appointment creation path
- accept patient name and phone in the request payload
- decide how guest identity is stored:
  - direct appointment fields for guest name/phone, or
  - lightweight patient record linked later to `User`
- add phone verification flow when feasible

Frontend:
- remove auth wall from booking form
- show guest fields when no current user exists
- after submission, prompt the user to verify phone or finish account setup

Recommendation:
- keep full account creation optional until after the first request is submitted

### Milestone 6: Professional Appointment Inbox

Outcome:
- clinics and dentists can process incoming requests

Backend / GraphQL:
- add appointment inbox queries for:
  - dentist-owned records where appropriate
  - clinic-admin-managed records
- add mutations for:
  - confirm appointment
  - reject appointment
  - cancel appointment
  - mark completed later if needed

Rules to define:
- who can confirm on behalf of a clinic
- whether dentist and clinic admin share visibility
- whether cancelled and rejected requests remain visible in history

Frontend:
- add appointment inbox UI in account area
- show clear status chips and action buttons

### Milestone 7: Query Expansion

Outcome:
- search covers more real patient language

Backend / GraphQL:
- expand matching from specialization-only to:
  - dentist names
  - clinic names
  - services/procedures

Frontend:
- show the chosen search context clearly on results page
- allow switching between doctors and clinics later if needed

Notes:
- this can start as simple server-side partial matching
- no heavy search engine is needed for V1

## Backend Plan

## 1. Search and Discovery

Recommended additions:
- introduce a clear search input object for dentist listing
- keep current filters, but add `query`

Recommended shape:

```graphql
dentists(
  city: String
  clinicId: ID
  specializationId: ID
  query: String
): [DentistProfile!]!
```

Query matching priority for V1:
- specialization name
- dentist full name
- clinic name
- service/procedure name when implemented

Keep it simple:
- SQL `ILIKE`-style matching is good enough initially
- no separate search service yet

## 2. Dentists Domain

Existing entities:
- `DentistProfile`
- `Specialization`
- `DentistSpecialization`
- `DentistCase`

Recommended next fields or summaries:
- price summary from linked clinic services if feasible
- primary clinic summary
- public-friendly location summary

Recommended scopes:
- `approved`
- `in_city(city)`
- `with_specialization(id)`
- `search(query)`

## 3. Clinics Domain

Existing entities:
- `Clinic`
- `ClinicAdmin`
- `ClinicMembership`
- `ClinicBranch`
- `ClinicService`
- `Service`
- `ServiceVariant`

Recommended next work:
- make sure clinic city/address/service pricing are easy to surface in list/profile UIs
- identify whether one branch should be treated as the "primary" branch for cards

## 4. Appointments Domain

Current state:
- request creation exists
- patient view of own requests exists

Recommended next work:
- add guest request creation
- store guest contact details safely
- define how guest requests become linked to users later
- add inbox queries for clinic admins
- decide whether dentists also need direct inbox access in V1
- add status transition mutations

Recommended statuses:
- `pending`
- `confirmed`
- `rejected`
- `cancelled`
- `completed`

Recommended V1 guest-booking fields:
- `patient_name`
- `patient_phone`
- `requested_at`
- `comment`
- selected doctor
- selected clinic

Recommended linkage strategy:
- if phone belongs to an existing user, attach the request there
- otherwise create a lightweight account or pending identity record after verification

## Frontend Plan

## 1. Home Page

Current issue:
- homepage only supports specialization selection

Target:
- marketplace-style search hero
- intent + city as the primary action

Suggested fields:
- text input for doctor / clinic / procedure
- city select
- CTA button

Secondary content:
- popular specialties
- popular procedures
- professional CTA block

## 2. Dentist Results Page

Current issue:
- useful filters exist, but the card design is not yet optimized for choosing and booking

Target card content:
- full name
- specialization list
- experience
- main clinic
- city or address hint
- price from
- primary CTA

Recommended CTA pair:
- `Профиль`
- `Записаться`

## 3. Clinics Results Page

Target:
- clinic-first browsing for users who trust organizations first

Card content:
- clinic name
- short description
- city/address snippet
- opening status if available
- trust signal
- CTA to clinic profile

## 4. Procedures Page

Target:
- browse entry point for people who think in procedures rather than specialties

Content:
- procedure groups
- popular procedures
- city-aware navigation into search results

## 5. Dentist Profile

Current state is already close to the MVP.

Improvements to prioritize:
- make booking block more prominent
- show clinic and address information more clearly
- surface service/price context if data allows
- allow guest request submission inside the booking UI

## 6. Booking UX

Recommended V1 booking form fields for guests:
- patient name
- phone
- preferred date/time
- optional comment

Recommended behavior:
- if logged in, prefill patient data
- if logged out, show the same form with identity/contact fields
- after successful request, show:
  - confirmation message
  - next-step explanation
  - optional account completion CTA

## 7. Account Area

Current state:
- patient can see own appointment requests

Next target:
- separate sections for:
  - my requests as patient
  - incoming requests for managed clinics
  - later incoming requests for dentist role if needed

## Suggested Implementation Sequence

1. Update planning/docs to lock the product direction.
2. Redesign home page around `query + city`.
3. Extend dentist search query with `query`.
4. Add clinic results page and procedures page.
5. Redesign dentist result cards for booking decisions.
6. Add guest appointment request flow.
7. Build clinic/dentist appointment inbox and status transitions.
8. Add procedure/service matching to search.
9. Revisit reviews, cases, and trust enrichment after the booking loop works.

## Out Of Scope For V1

- separate auth systems for patients, doctors, and clinics
- live calendar scheduling
- payments
- advanced map exploration
- complex ranking models
- verified review mechanics

## Practical Recommendation

If we want the strongest next build step for this repo, it should be:

1. homepage redesign around `query + city`
2. search API support for `query`
3. booking-oriented dentist list cards
4. guest appointment request flow

That is the shortest path from the current state to a product that feels much more like
the useful part of `doq.kz`.
