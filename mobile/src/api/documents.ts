// The app's GraphQL documents. Plain strings tagged for graphql-codegen, which
// reads them from here and writes their types to ./generated/types.ts.

// Professionals sign in with a password; patients will sign in with a code.
export const LOGIN_USER = /* GraphQL */ `
  mutation LoginUser($input: LoginUserInput!) {
    loginUser(input: $input) {
      token
      user { id firstName lastName role }
      errors { code field }
    }
  }
`

export const CURRENT_USER = /* GraphQL */ `
  query CurrentUser {
    currentUser { id firstName lastName role managedClinics { id name } dentistProfile { id } }
  }
`

export const INCOMING_REQUESTS = /* GraphQL */ `
  query IncomingRequests {
    incomingAppointmentRequests {
      id
      status
      requestedAt
      comment
      patientName
      patientPhone
      clinic { id name }
      dentistProfile { id fullName }
    }
  }
`

export const UPDATE_REQUEST_STATUS = /* GraphQL */ `
  mutation UpdateRequestStatus($input: UpdateAppointmentStatusInput!) {
    updateAppointmentStatus(input: $input) {
      appointment { id status }
      errors { code field message }
    }
  }
`

export const REGISTER_PUSH_DEVICE = /* GraphQL */ `
  mutation RegisterPushDevice($input: RegisterPushDeviceInput!) {
    registerPushDevice(input: $input) { success }
  }
`

export const UNREGISTER_PUSH_DEVICE = /* GraphQL */ `
  mutation UnregisterPushDevice($input: UnregisterPushDeviceInput!) {
    unregisterPushDevice(input: $input) { success }
  }
`

// Signing in by a one-time code: ask for one, then trade it for a token.
export const CODE_CHANNEL = /* GraphQL */ `
  query CodeChannel {
    codeChannel
  }
`

export const REQUEST_PHONE_CODE = /* GraphQL */ `
  mutation RequestPhoneCode($input: RequestPhoneVerificationInput!) {
    requestPhoneVerification(input: $input) {
      success
      errors { code field }
    }
  }
`

export const LOGIN_WITH_PHONE_CODE = /* GraphQL */ `
  mutation LoginWithPhoneCode($input: LoginWithPhoneCodeInput!) {
    loginWithPhoneCode(input: $input) {
      token
      errors { code field }
    }
  }
`

// The catalogue, for tying a case to the procedure it shows.
export const SERVICES = /* GraphQL */ `
  query Services {
    services { id name category }
  }
`

export const MY_SCHEDULE = /* GraphQL */ `
  query MySchedule {
    mySchedule {
      clinics { clinicId clinicName hours { weekday startsAt endsAt } }
      daysOff { id startsOn endsOn }
    }
  }
`

export const ADD_DAY_OFF = /* GraphQL */ `
  mutation AddDayOff($input: AddDayOffInput!) {
    addDayOff(input: $input) {
      dayOff { id }
      errors { code }
    }
  }
`

export const REMOVE_DAY_OFF = /* GraphQL */ `
  mutation RemoveDayOff($input: RemoveDayOffInput!) {
    removeDayOff(input: $input) { success }
  }
`

export const MY_DENTIST_OVERVIEW = /* GraphQL */ `
  query MyDentistOverview {
    myDentistOverview {
      fullName
      ratingAverage
      reviewsCount
      documentsVerified
      tagCounts { tag count }
      recentReviews { id rating body tags authorName createdAt }
      cases { id title status procedureName photosCount createdAt }
    }
  }
`

// What the patient side reads: cities, the catalogue for the problem chips, a
// page of cards, and the patient's own requests.
export const CITIES = /* GraphQL */ `
  query Cities {
    cities { slug name }
  }
`

export const CATALOGUE = /* GraphQL */ `
  query Catalogue {
    specializations { slug }
    services { slug }
  }
`

export const DENTIST_CARDS = /* GraphQL */ `
  query DentistCards(
    $citySlug: String!
    $query: String
    $specializationSlug: String
    $serviceSlug: String
    $sort: String
    $page: Int
    $nearLatitude: Float
    $nearLongitude: Float
  ) {
    dentistCards(
      citySlug: $citySlug
      query: $query
      specializationSlug: $specializationSlug
      serviceSlug: $serviceSlug
      sort: $sort
      page: $page
      nearLatitude: $nearLatitude
      nearLongitude: $nearLongitude
    ) {
      totalCount
      page
      totalPages
      cards {
        id
        fullName
        specializations
        yearsOfExperience
        ratingAverage
        reviewsCount
        documentsVerified
        casesCount
        priceFrom
        priceTo
        clinic { id name address district latitude longitude citySlug }
        slots { date times }
        distanceKm
      }
    }
  }
`

export const MY_REQUESTS = /* GraphQL */ `
  query MyRequests {
    myAppointmentRequests {
      id
      status
      requestedAt
      cancellable
      reviewable
      clinic { id name }
      dentistProfile { id fullName }
    }
  }
`

export const DENTIST_DETAIL = /* GraphQL */ `
  query DentistDetail($id: ID!) {
    dentistDetail(id: $id) {
      id
      fullName
      bio
      specializations
      yearsOfExperience
      ratingAverage
      reviewsCount
      documentsVerified
      clinics { id name address district latitude longitude citySlug consultationPrice hasSchedule slots { date times } }
      cases {
        id title description procedureName visitsCount priceFrom priceTo
        photos { stage view thumbUrl largeUrl }
      }
      tagCounts { tag count }
      reviews { id rating body tags authorName createdAt }
    }
  }
`

// Booking: a guest proves the phone first; a signed-in patient already has.
export const CONFIRM_PHONE_CODE = /* GraphQL */ `
  mutation ConfirmPhoneCode($input: ConfirmPhoneVerificationInput!) {
    confirmPhoneVerification(input: $input) {
      verified
      errors { code }
    }
  }
`

export const CREATE_REQUEST = /* GraphQL */ `
  mutation CreateRequest($input: CreateAppointmentRequestInput!) {
    createAppointmentRequest(input: $input) {
      appointment { id status }
      token
      errors { code field }
    }
  }
`

export const CREATE_REVIEW = /* GraphQL */ `
  mutation CreateReview($input: CreateReviewInput!) {
    createReview(input: $input) {
      success
      errors { code }
    }
  }
`

export const DELETE_ACCOUNT = /* GraphQL */ `
  mutation DeleteAccount {
    deleteAccount(input: {}) { outcome }
  }
`

export const APP_CONFIG = /* GraphQL */ `
  query AppConfig {
    appConfig { minSupportedVersion latestVersion iosStoreUrl androidStoreUrl }
  }
`

// Days with a free time, from a given day: the next ones for a search card's
// arrows, or the whole two months for "Другие даты" on a dentist's page.
export const AVAILABLE_SLOTS = /* GraphQL */ `
  query AvailableSlots($dentistProfileId: ID!, $clinicId: ID!, $days: Int, $from: ISO8601Date) {
    availableSlots(dentistProfileId: $dentistProfileId, clinicId: $clinicId, days: $days, from: $from) {
      date
      times
    }
  }
`
