# Dentistry Product Plan

## Product Summary

Dentistry is a platform for discovering dentists and clinics, evaluating trust signals
(profile, clinic, reviews, portfolio), and later booking appointments.

The reference direction is similar to `doq.kz`, but this project does not need to copy
that product one-to-one. The goal is to build a simpler, cleaner first version with a
solid backend/domain foundation.

## Product Goal

Help a patient answer these questions:

1. Which dentist near me is suitable for my problem?
2. Where does this dentist work?
3. Can I trust this dentist or clinic?
4. How do I contact or book them?

## Core Personas

### 1. Guest / Unauthenticated User

Can:
- search dentists nearby
- filter dentists
- view results on list and map
- open dentist profile
- see dentist bio, experience, specializations, clinics
- see reviews
- see portfolio / clinical cases if available
- start appointment flow

Should not need authentication for discovery.

### 2. Authenticated Patient

Can:
- keep an account
- submit appointment requests
- see their own appointment requests
- later manage appointment status updates beyond the first request
- later leave reviews
- later save favorites/history if needed

At the current stage, this role can stay very small. Authentication exists mainly to
prepare for booking, reviews, and account-based actions.

### 3. Dentist

Can:
- create or claim a dentist profile
- manage professional information
- manage portfolio / cases
- accept or send clinic relationship requests
- later manage schedule and appointment availability

### 4. Clinic Admin

Can:
- create and manage clinics
- invite dentists to join clinic
- accept dentist requests
- manage clinic branches, services, and later schedules

## Recommended Account Model

Use one `User` account for authentication, and attach capabilities/entities to it.

Recommended model:
- `User` = authentication + identity
- `DentistProfile` = professional dentist entity linked to a user
- `Clinic` = organization
- `ClinicAdmin` = relationship giving a user management access to a clinic
- `ClinicMembership` = relationship between dentist profile and clinic

This is better than separate login systems for patient, dentist, and clinic admin.
One person may be both a patient and a dentist, or manage one/more clinics.

## Dentist-Clinic Relationship

Your idea here is good and should stay.

Recommended behavior:
- clinic can invite dentist
- dentist can request joining clinic
- both sides must confirm
- membership becomes active only after both confirmations

This matches the current domain model direction and is a strong trust/safety rule.

## Product Scope by Phase

### Phase 1: Public Discovery MVP

Goal: a guest can discover dentists and decide whom to contact.

Features:
- dentist list page
- filters: city, district/area, specialization, clinic, rating later
- map view
- dentist profile page
- dentist's clinics
- reviews
- portfolio/cases

Notes:
- this is the most important product phase
- booking can be deferred if needed

### Phase 2: Identity and Ownership

Goal: users can own and manage professional entities.

Features:
- user registration/login
- create dentist profile
- create clinic
- clinic admin management
- dentist-clinic invitations and confirmations

### Phase 3: Appointment Flow

Goal: patient can request or book a visit.

Features:
- choose clinic
- choose dentist
- choose date/time
- submit appointment request
- appointment statuses

Recommendation:
- start with appointment requests, not full live scheduling
- real-time availability is much harder and can come later

### Phase 4: Trust and Retention

Features:
- verified reviews
- favorites
- visit history
- profile completeness
- moderation/admin tools

## Recommended MVP Priority

If you want the smallest realistic MVP, prioritize in this order:

1. public dentist discovery
2. dentist profile page
3. clinic page and dentist-clinic relationship
4. auth/account ownership
5. appointment requests

This order is stronger than building private office/account features first, because
the public marketplace side is the main product value.

## GraphQL / Domain Advice

### Public vs Private API

You do not need two full GraphQL schemas yet.

Recommended approach for now:
- one schema
- clear public queries
- clear session-aware queries
- guarded private mutations/queries

Add explicit auth rules in resolvers/mutations instead of trying to force a large
public/private split too early.

### Domain Suggestions

Current domains are close, but product-wise these are the clearest long-term domains:
- `auth`
- `dentists`
- `clinics`
- `appointments`
- `reviews`
- `search`

`appointments`, `reviews`, and `search` can be introduced only when the product
actually reaches those phases.

## Main Product Risks

### 1. Starting from internal cabinet features too early

Risk:
- building clinic/dentist management before strong public discovery

Why it matters:
- the product's user value starts with search and trust, not admin panels

### 2. Making scheduling too complex too early

Risk:
- trying to build full calendar synchronization and time-slot logic immediately

Recommendation:
- start with appointment request flow

### 3. Mixing account roles with separate account types

Risk:
- one person needing multiple accounts

Recommendation:
- keep one user account, multiple attached capabilities

## Concrete Next Product Tasks

1. Expand dentist search/filter fields, starting with city and clinic.
2. Define clinic/dentist-side appointment inbox workflows.
3. Define appointment status transitions and permissions.
4. Decide when reviews should unlock relative to completed visits.
5. Only then deepen map search or live scheduling.

## MVP Build Checklist

### A. Public Discovery

Pages:
- home / search landing
- dentist list page
- dentist profile page
- clinic profile page

Backend entities needed:
- `DentistProfile`
- `Specialization`
- `Clinic`
- `ClinicMembership`
- later `Review`
- later `DentistCase`

Public queries to add:
- dentists list
- dentist by slug/id
- clinics for dentist
- clinic by slug/id
- search filters / aggregations

Frontend pieces to build:
- search/filter panel
- dentist cards
- map/list toggle
- profile blocks for dentist and clinic

Definition of done:
- guest can search and open dentist profile without authentication

### B. Ownership and Backoffice Foundation

Pages:
- my account
- create/edit dentist profile
- create/edit clinic
- clinic team / invitations

Private mutations to add:
- create dentist profile
- update dentist profile
- create clinic
- update clinic
- invite dentist to clinic
- request join clinic
- accept/reject invitation
- accept/reject join request

Definition of done:
- one authenticated user can manage their dentist profile and/or clinic access

### C. Appointment Requests

Pages:
- appointment request form
- my appointment requests
- clinic/dentist request inbox later

Entities needed:
- `Appointment`
- appointment status enum

Recommended statuses:
- `pending`
- `confirmed`
- `rejected`
- `cancelled`
- `completed`

Important recommendation:
- do not start with live availability engine
- store requested slot first, then let clinic/dentist confirm

Current implementation status:
- patient can create an appointment request from a dentist profile
- patient can view their own requests in account
- clinic/dentist inbox and status updates are still next

## Public Profile Requirements

### Dentist Public Profile

Should include:
- full name
- photo/avatar
- specializations
- city / working areas
- experience
- about/bio
- clinics where the dentist works
- portfolio/cases later
- reviews later

Optional later:
- education
- certificates
- languages
- consultation price

### Clinic Public Profile

Should include:
- clinic name
- logo/photos
- city and address
- phone and contact info
- working hours later
- available services
- dentists working there
- reviews later

## Search Requirements

For MVP, search should stay simple.

Start with filters:
- city
- specialization
- clinic

Add later only if needed:
- district
- rating
- price range
- nearest by coordinates

Recommendation:
- do not start with complex geo infrastructure
- city + optional district is enough for the first version
- real map search can come after list search works well

## Data / Domain Notes

### Dentist Identity

Keep `DentistProfile` as the public professional entity.
`User` should not be treated as the public dentist page directly.

### Clinic Membership

Current `ClinicMembership` direction is correct.

It should represent:
- invitation from clinic to dentist
- request from dentist to clinic
- mutual confirmation
- active working relationship

### Reviews

Do not block MVP on reviews if they slow you down.

If added, use a simple first version:
- author user
- target dentist or clinic
- rating
- text
- created_at

You can decide later whether this should be two tables or one polymorphic table.

## Suggested Implementation Order

### Milestone 1
- dentist public list
- dentist public profile
- specialization filters

### Milestone 2
- clinic public profile
- dentist-clinic links on both sides

### Milestone 3
- account ownership flows
- create/edit dentist profile
- create/edit clinic
- invitations and confirmations

### Milestone 4
- appointment requests

### Milestone 5
- appointment inbox and status management

### Milestone 6
- reviews
- portfolio/cases
- map improvements

## Open Product Decisions

These still need explicit decisions later:
- will patients book instantly or send request first?
- are reviews available only after confirmed visit, or open initially?
- does a dentist belong to one main city, or many working locations?
- do clinics have one address or multiple branches in MVP?
- do you need moderation before profiles become public?
- should appointments be managed by clinic admins, dentist profile owners, or both?

## Short Version

This project should become:

"A dental discovery and trust platform where patients find nearby dentists and clinics,
evaluate profiles/reviews/portfolio, and later book appointments; professionals and
clinics manage their presence through one shared account system."
