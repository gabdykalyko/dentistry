# Dentistry Product Plan

## Product Positioning

Dentistry should become a dentistry-focused marketplace inspired by the product logic of
`doq.kz`.

That means:
- users start with intent, not with account creation
- search should feel local very early
- doctors should be easy to compare quickly
- booking or appointment request should be the main action

We should borrow that logic without copying the full product surface.

## Product Goal

Help a patient answer these questions fast:

1. Which dentist can help with my problem?
2. Which clinic and city is that dentist available in?
3. Is this option trustworthy enough to contact?
4. Can I send an appointment request right now?

## Core Product Thesis

For V1, the first real search context should be:

`specialty / procedure / doctor / clinic` + `city`

Not:
- account type first
- complex map exploration first
- reviews and scheduling depth first

This mirrors the strongest part of `doq.kz`: discovery starts from medical intent in a
local context.

## Core User Flow

1. User opens the home page.
2. User enters a specialty, procedure, doctor, or clinic.
3. User selects a city.
4. User lands on doctor-first search results.
5. User compares several options quickly.
6. User opens a doctor profile.
7. User sends an appointment request to a doctor/clinic.

## Primary Personas

### Guest

Can:
- search dentists
- choose city
- browse doctor-first results
- open dentist and clinic profiles
- see enough information to decide whether to book

Should not need authentication for discovery.

### Patient

Can:
- keep one account
- send appointment requests
- view personal appointment requests
- later manage cancellations, history, and reviews

### Dentist

Can:
- create or claim a public dentist profile
- manage profile data
- connect to clinics
- receive appointment requests through clinics

### Clinic Admin

Can:
- create and manage clinics
- manage services and doctors
- receive and process appointment requests

## Account Model

Use one account system only.

Recommended model:
- `User` = authentication and identity
- `DentistProfile` = professional entity
- `Clinic` = organization
- `ClinicAdmin` = clinic management access
- `ClinicMembership` = dentist-clinic relationship

Onboarding entry points may differ:
- `Я пациент`
- `Я врач`
- `Я клиника`

But they should all resolve into the same `User`.

This is better than separate auth systems because:
- it matches the current architecture
- one person may have multiple roles
- separate auth flows add complexity without strong early product value

## Search Model

### V1 Search Entities

- specialties
- procedures
- dentists
- clinics
- city

### V1 Search Behavior

- city should be required or strongly defaulted
- results should default to dentists first
- clinics can exist as a secondary result mode
- filters should stay simple in the first release

### Location Recommendation

Location should matter from the start.

The product should behave more like:
- "find an orthodontist in Almaty"

Not like:
- "browse all dentists everywhere and then narrow later"

That is the strongest fit for appointment intent.

## V1 Pages

### 1. Home Page

Primary search block:
- search input: `Врач, клиника или процедура`
- city selector
- main CTA: `Найти`

Secondary navigation:
- `Врачи`
- `Клиники`
- `Процедуры`

Support/trust blocks:
- why book here
- popular specialties
- popular procedures
- CTA for clinics/doctors to join

The main page should feel like a booking marketplace, not a static brochure.

### 2. Doctor Results Page

Results default:
- doctors first

V1 filters:
- city
- specialization
- clinic

Possible later filters:
- adult / children
- next available date
- rating
- nearest

Doctor card should show:
- photo or placeholder
- full name
- specialization
- experience
- primary clinic
- city or address snippet
- price from, if available
- trust signal
- CTA: `Профиль`
- CTA: `Записаться` or `Отправить заявку`

### 3. Clinics Results Page

Results default:
- secondary to doctors, but directly reachable from navigation and search intent

Clinic card should show:
- logo or placeholder
- clinic name
- short description
- city and address snippet
- opening status or working-hours summary if available
- trust signal
- CTA: `Профиль клиники`

This page is useful for patients who trust clinics first and only then choose a dentist.

### 4. Procedures Page

Purpose:
- let users browse procedure categories in their city
- route a procedure into doctor-first or clinic-aware results

V1 content:
- procedure groups
- popular procedures
- city-aware links

This page is especially useful for users who search by problem rather than specialty.

### 5. Doctor Profile Page

Must include:
- full name
- specializations
- bio
- years of experience
- clinics where the dentist accepts patients
- addresses and contact details
- appointment request form

Can come later:
- reviews
- before/after cases
- education
- languages

Layout recommendation:
- profile/trust content on the left
- booking card on the right on desktop
- booking block should stay highly visible

### 6. Clinic Profile Page

Must include:
- clinic name
- city and address
- contacts
- services
- active dentists

Can come later:
- branches
- reviews
- gallery

## Appointment Model

V1 should be request-based, not live-slot booking.

Patient submits:
- doctor
- clinic
- preferred date/time
- comment
- patient name
- patient phone

Guest appointment requests should be allowed.

Recommended V1 behavior:
- guest can submit a request without full registration
- phone is the main identifier
- SMS verification should be added when feasible
- account completion can happen after the request is submitted

Statuses:
- `pending`
- `confirmed`
- `rejected`
- `cancelled`
- `completed`

Why:
- easier to launch
- better fit for mixed clinic maturity
- avoids building a full scheduling engine too early
- avoids losing users on forced registration before the first booking attempt

## Guest Booking Flow

Recommended flow:

1. User chooses doctor/clinic/time.
2. User opens booking modal or booking block.
3. User enters:
   - patient name
   - phone
   - preferred date/time
   - optional comment
4. System creates an appointment request even if the user is not logged in.
5. System asks for SMS confirmation now or shortly after.
6. System links the request to:
   - an existing user, or
   - a newly created lightweight patient account/profile
7. User can complete full account setup later.

This is better than forcing registration before request creation.

## Professional Onboarding

### Dentist Onboarding

- create or edit dentist profile
- choose specializations
- request clinic membership

### Clinic Onboarding

- create clinic
- add services
- invite dentists

These are important, but should stay secondary to public discovery in V1.

## Moderation

Public visibility rules:
- dentist profile is public only after approval
- clinic is public only after approval
- moderators can hide low-quality or incorrect records

Moderation is an important trust layer for a medical marketplace and should stay in the
MVP.

## MVP Scope

### Must Have

All of the below is built as of 2026-08-23. See `docs/implementation_plan.md`
for what is left.


- home page centered on query + city
- doctor-first results page
- clinics results page
- procedures page
- doctor profile
- clinic profile
- request-based appointment flow, including guest requests
- one account system
- dentist/clinic ownership
- appointment inbox/status management for professionals

### Should Wait

- separate account systems
- live scheduling slots — **partly revisited**: the dentist publishes hours and
  the patient picks a free half hour, but there is no holds-and-reschedules
  engine and the clinic still confirms. That middle step was worth taking early
  because the reference product books by time, and a request into the void
  loses against it.
- advanced geo search
- heavy map UX
- payments
- advanced ranking
- verified reviews

## Definition Of A Good First Version

The first version is successful if:

- a patient can find dentists in a city
- a patient can compare options quickly
- a patient can open dentist and clinic profiles
- a patient can send an appointment request
- dentists and clinics can create and manage their presence

## Product Risks

### 1. Starting with internal cabinet complexity

Risk:
- overbuilding doctor/clinic back office before public demand-side value is strong

### 2. Making discovery too generic

Risk:
- building a broad directory without strong city-aware search intent

### 3. Building full scheduling too early

Risk:
- spending too much effort on live availability before request-based booking proves value

### 4. Splitting user identity into separate auth systems

Risk:
- forcing users into rigid account types and duplicating auth complexity

## Recommended Next Product Moves

The five moves this section used to list — search-led home page, booking
oriented cards, professional inbox with status transitions, procedure and
clinic search intent, and holding trust layers until the loop worked — are
done.

What the product needs now is not more product:

1. Be findable. Discovery pages do not exist for search engines, which removes
   the acquisition channel this whole positioning depends on.
2. Have supply. No document here answers where the dentists and clinics come
   from, and the marketplace is worth nothing without them.
3. Actually deliver the one-time codes, which means an SMS provider.
4. Then the rest of the trust layer: reviews shipped, portfolio and cases have
   not.
5. Then mobile, professional side first — a patient needs a dentist once a
   year and will not keep an app for that, but a clinic that answers slowly
   breaks the loop.
