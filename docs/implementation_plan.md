# Dentistry Implementation Plan

## Goal

Turn the product plan into a practical build order across backend, GraphQL, and frontend.

This document is intentionally MVP-focused. It should help answer:
- what to build next
- where it belongs
- what can wait until later

## Current State

Already present:
- user authentication
- current user session query
- basic GraphQL setup with codegen
- specialization list on the main page
- public dentist list and dentist profile pages
- public clinic profile page
- account ownership flows for dentist profiles and clinics
- dentist-clinic invitation/request/response flows
- moderation queue for dentists and clinics
- appointment request creation and current user appointment list
- domain models for users, dentists, clinics, services, memberships, and appointments

Still missing for real MVP value:
- richer discovery filters such as city and clinic
- clinic/dentist-side appointment inbox and status management
- reviews and dentist portfolio/cases
- map/location improvements

## Delivery Order

### Milestone 1: Public Dentist Discovery

Status:
- mostly complete

Outcome:
- guest user can browse dentists and open dentist profile

### Milestone 2: Public Clinic Pages

Status:
- complete

Outcome:
- guest user can browse clinic details and see dentist-clinic links

### Milestone 3: Ownership Flows

Status:
- complete

Outcome:
- authenticated users can create/manage dentist profiles and clinics

### Milestone 4: Dentist-Clinic Invitations

Status:
- complete

Outcome:
- clinics and dentists can establish active relationships

### Milestone 5: Appointment Requests

Status:
- initial MVP complete

Outcome:
- patient can submit appointment request

### Milestone 6: Appointment Management

Outcome:
- clinic/dentist side can review incoming requests and update statuses

## Backend Plan

## 1. Dentists Domain

### Existing model
- `DentistProfile`
- `Specialization`
- `DentistSpecialization`
- `DentistCase`

### Needed next

Add or confirm fields on `DentistProfile`:
- public slug or human-friendly identifier
- `bio`
- `years_of_experience`
- `city`
- `status`
- avatar/photo if missing

Recommended scopes:
- `approved`
- `in_city(city)`
- `with_specialization(id)`

Recommended later:
- `search(query)`

### Public dentist queries

Add:
- `dentists(filters)`
- `dentist(id:)` or `dentist(slug:)`

Filters for MVP:
- `city`
- `specialization_id`
- maybe `clinic_id`

Do not add complex geo search yet.

## 2. Clinics Domain

### Existing model
- `Clinic`
- `ClinicAdmin`
- `ClinicMembership`
- `ClinicBranch`
- `ClinicService`

### Needed next

Add or confirm fields on `Clinic`:
- public slug
- description/about
- city
- address
- phone
- email
- status

Recommended scopes:
- `approved`
- `in_city(city)`

### Public clinic queries

Add:
- `clinic(id:)` or `clinic(slug:)`
- maybe `clinics(filters)` later

## 3. Reviews Domain

Not required for the first deliverable if it slows progress.

Recommended first version:
- simple dentist reviews first, clinic reviews later
- keep model small

Possible shape:
- `Review`
- `author_id`
- `dentist_profile_id` or polymorphic target later
- `rating`
- `body`

Recommendation:
- delay schema/API work until public dentist page exists

## 4. Appointments Domain

Initial version is now implemented.

Recommended first model:
- `Appointment`
- `patient_id`
- `dentist_profile_id`
- `clinic_id`
- optional `clinic_branch_id`
- requested datetime
- comment
- status

Recommended statuses:
- `pending`
- `confirmed`
- `rejected`
- `cancelled`
- `completed`

Important:
- start with appointment requests
- do not implement full timeslot engine first

Implemented now:
- `Appointment` model and GraphQL type
- `createAppointmentRequest`
- `myAppointmentRequests`
- request form on dentist profile page
- "my requests" section on account page

Recommended next:
- add clinic/dentist inbox queries
- add `confirmAppointment`, `rejectAppointment`, and `cancelAppointment`
- decide who is allowed to confirm requests on behalf of a clinic

## GraphQL Plan

Use one schema with explicit grouping.

## Public Queries

Add these first:
- `specializations`
- `dentists(filters)`
- `dentist(id/slug)`
- `clinic(id/slug)`

Possible query object shapes:

```graphql
dentists(filters: {
  city: String
  specializationId: ID
  clinicId: ID
})

dentist(slug: String!)
clinic(slug: String!)
```

### Dentist list result should include
- id
- slug
- name
- avatar
- specializations
- city
- yearsOfExperience
- active clinics summary

### Dentist profile should include
- all public fields
- clinics
- cases later
- reviews later

### Clinic profile should include
- name
- logo/photos
- city/address
- services
- dentists

## Session-Aware Queries

Keep:
- `currentUser`
- `myAppointmentRequests`

Later add:
- `myDentistProfile`
- `myClinics`
- `myInvitations`

## Private Mutations

### Ownership
- `createDentistProfile`
- `updateDentistProfile`
- `createClinic`
- `updateClinic`

### Memberships
- `inviteDentistToClinic`
- `requestClinicMembership`
- `acceptClinicInvitation`
- `rejectClinicInvitation`
- `acceptClinicRequest`
- `rejectClinicRequest`

### Appointments
- `createAppointmentRequest`
- `cancelAppointmentRequest`
- `confirmAppointment`
- `rejectAppointment`

## Resolver/Mutation Rules

For all private operations:
- require authenticated user
- keep permission checks in one place
- use policy/helper methods instead of repeating inline checks

Examples:
- only clinic admin can invite dentist on behalf of clinic
- only profile owner can edit dentist profile
- only invited/requested side can confirm membership

## Frontend Plan

## 1. Public Pages

Create:
- `pages/DentistsPage`
- `pages/DentistProfilePage`
- `pages/ClinicProfilePage`

Supporting widgets/features:
- search filters
- dentist list
- dentist card
- clinic summary block
- specialization filter

Recommendation:
- build list-first
- map can be simple placeholder or deferred

## 2. Account / Ownership Pages

Already present:
- account overview page
- dentist profile editor
- clinic editor
- clinic invitations and membership response UI

## 3. Appointment UI

Already present:
- appointment request form on dentist profile page
- my requests section on account page

Create next:
- clinic/dentist inbox for incoming requests
- status change actions for appointments

## Suggested Frontend Structure

Keep current FSD direction, but grow only as needed.

Suggested additions:
- `pages/DentistsPage`
- `pages/DentistProfilePage`
- `pages/ClinicProfilePage`
- `widgets/DentistSearch`
- `widgets/DentistList`
- `widgets/DentistProfileHeader`
- `widgets/ClinicProfileHeader`
- `features/auth/*` later if auth UI grows

## API Task Breakdown

### First API increment
- `GetSpecializations`
- `GetDentists`
- `GetDentist`
- `GetClinic`

### Second API increment
- `CreateDentistProfile`
- `UpdateDentistProfile`
- `CreateClinic`
- `UpdateClinic`

### Third API increment
- membership invitation/request mutations

### Fourth API increment
- appointment request mutations and queries

## Suggested Next Coding Steps

If starting immediately, do this next:

1. add city and clinic filters to dentist discovery
2. add appointment inbox queries for clinics and dentists
3. add appointment status mutations
4. expose appointment state in account/backoffice UI
5. only then move to reviews or richer search

This is the shortest path to visible product progress.

## Things To Avoid Right Now

- full public/private schema split
- complex geospatial search
- live scheduling engine
- overdesigned admin cabinet
- advanced moderation workflow before public pages exist

## Definition of a Good MVP

The MVP is good if:
- a guest can discover dentists by simple filters
- a guest can trust what they see from profile + clinic data
- an authenticated user can begin owning/managing dentist or clinic presence
- appointment requests can be submitted without complex scheduling logic
