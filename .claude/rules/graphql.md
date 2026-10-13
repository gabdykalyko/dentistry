---
paths:
  - "app/graphql/**"
  - "app/domains/**"
  - "spec/requests/**"
---

# GraphQL and domain code

- One schema (`DentistrySchema`). In `QueryType` and `MutationType` keep the
  sections: Relay support, public catalogue, session-aware, private/account. Do
  not let them become a flat list.
- Namespace by domain: `Auth::GQL::Users::*`, `Dentists::GQL::*`,
  `Clinics::GQL::*`, `Appointments::GQL::*`. Domain services live in
  `app/domains/<domain>/services`.
- `/graphql` is public, so `max_depth`, `max_complexity` and
  `max_query_string_tokens` are set on the schema. If a legitimate new query
  trips one, raise it on purpose and say why in the commit.
- Auth goes through the helpers in `app/graphql/graphql_authentication.rb`,
  used from the base resolver/mutation classes: `current_user`,
  `authenticated?`, `require_current_user!`, `sign_in_user!`,
  `sign_out_current_user!`. Do not reach into `context[:current_user]`.
- Private operations: enforce auth, keep permission checks explicit, and
  return a clear GraphQL error for a forbidden action rather than a silent
  `nil`.
- Mutations return typed error payloads with stable codes (`SLOT_UNAVAILABLE`,
  `INVALID_CODE`…). Clients translate the code; the server never sends UI copy.
  The Expo app will rely on these codes, so do not rename one casually.
- Keep mutations thin. Multi-step rules go into a domain service, e.g. the
  appointment request flow.
- Appointment status changes are whitelisted per actor in
  `UpdateStatusMutation`: a manager gets the full table, the patient gets
  `cancelled` and nothing else. Never accept a free-form status.
- A listing computes slots with `Appointments::Services::SlotBoard` (a fixed two
  queries per page). `SlotFinder` answers for one dentist and queries per day,
  so it must never run inside a list.
- After changing the schema or a `.graphql` document under
  `app/javascript/shared/api/`, run `npm run codegen`. Never edit
  `generated/types.ts` by hand; `bin/ci` fails when it is stale.
- Test at the boundary: request specs that post a GraphQL document, with auth
  and permission cases first.
