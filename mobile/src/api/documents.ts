// The app's GraphQL documents. Plain strings tagged for graphql-codegen, which
// reads them from here and writes their types to ./generated/types.ts.

// Everyone signs in through the Telegram bot (beta): start a login (the server
// makes the token and the secret), open the link, poll until confirmed; the
// confirmed poll hands over the app's token.
export const START_TELEGRAM_LOGIN = /* GraphQL */ `
  mutation StartTelegramLogin($input: StartTelegramLoginInput!) {
    startTelegramLogin(input: $input) {
      url
      token
      secret
      code
      errors { code }
    }
  }
`

export const POLL_TELEGRAM_LOGIN = /* GraphQL */ `
  mutation PollTelegramLogin($input: PollTelegramLoginInput!) {
    pollTelegramLogin(input: $input) {
      status
      token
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
      patientTelegramUrl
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
      affected { id requestedAt patientName clinic { name } }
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
  query Catalogue($citySlug: String) {
    specializations(citySlug: $citySlug) { slug }
    services(citySlug: $citySlug) { slug }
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
        photoUrl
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
      clinic { id name address citySlug latitude longitude whatsapp }
      dentistProfile { id fullName whatsapp }
    }
  }
`

export const DENTIST_DETAIL = /* GraphQL */ `
  query DentistDetail($id: ID!) {
    dentistDetail(id: $id) {
      id
      fullName
      photoUrl
      bio
      specializations
      yearsOfExperience
      ratingAverage
      reviewsCount
      documentsVerified
      clinics { id name address district latitude longitude citySlug consultationPrice hasSchedule slots { date times } moreTimesOn }
      cases {
        id title description procedureName visitsCount priceFrom priceTo
        photos { stage view thumbUrl largeUrl }
        credit { authors article url licence licenceUrl }
      }
      tagCounts { tag count }
      reviews { id rating body tags authorName createdAt }
    }
  }
`

// A clinic's page: what the site's /clinic/:id shows, in one request.
export const CLINIC_DETAIL = /* GraphQL */ `
  query ClinicDetail($id: ID!) {
    clinicDetail(id: $id) {
      id name description city citySlug district address latitude longitude phone whatsapp licenseNumber
      ratingAverage reviewsCount logoUrl photoUrls branchNames
      openingHours { weekday opensAt closesAt }
      services { id priceFrom priceTo notes service { id name category } serviceVariant { id name } }
      dentists {
        id fullName photoUrl specializations yearsOfExperience ratingAverage reviewsCount
        consultationPrice hasSchedule slots { date times }
      }
      tagCounts { tag count }
      reviews { id rating body tags authorName createdAt }
    }
  }
`

// Booking: a guest proves the phone first; a signed-in patient already has.
export const CREATE_REQUEST = /* GraphQL */ `
  mutation CreateRequest($input: CreateAppointmentRequestInput!) {
    createAppointmentRequest(input: $input) {
      appointment { id status }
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

export const REPORT_REVIEW = /* GraphQL */ `
  mutation ReportReview($input: ReportReviewInput!) {
    reportReview(input: $input) {
      success
      errors { code field }
    }
  }
`

export const REPORT_CASE = /* GraphQL */ `
  mutation ReportCase($input: ReportCaseInput!) {
    reportCase(input: $input) {
      success
      errors { code field }
    }
  }
`

export const LOGOUT_USER = /* GraphQL */ `
  mutation LogoutUser {
    logoutUser(input: {}) { success }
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

// The cabinet: what a dentist or a clinic admin edits about themselves. One
// query for the profile, the managed clinics with their prices, and the
// dentist–clinic links on both sides.
export const CABINET = /* GraphQL */ `
  query Cabinet {
    currentUser {
      id
      dentistProfile { id bio status yearsOfExperience specializations { id name } }
      managedClinics {
        id name description city address phone email whatsapp status rejectionReason
        services { id priceFrom priceTo notes service { id name } serviceVariant { id name } }
      }
    }
    myClinicMemberships { id status clinic { id name } dentistProfile { id fullName } }
  }
`

export const SPECIALIZATIONS = /* GraphQL */ `
  query Specializations {
    specializations { id name }
  }
`

export const SERVICE_VARIANTS = /* GraphQL */ `
  query ServiceVariants {
    services { id name serviceVariants { id name } }
  }
`

export const UPSERT_DENTIST_PROFILE = /* GraphQL */ `
  mutation UpsertDentistProfile($input: UpsertDentistProfileInput!) {
    upsertDentistProfile(input: $input) {
      dentistProfile { id }
      errors { code field }
    }
  }
`

export const CREATE_CLINIC = /* GraphQL */ `
  mutation CreateClinic($input: CreateClinicInput!) {
    createClinic(input: $input) {
      clinic { id }
      errors { code field }
    }
  }
`

export const UPDATE_CLINIC = /* GraphQL */ `
  mutation UpdateClinic($input: UpdateClinicInput!) {
    updateClinic(input: $input) {
      clinic { id }
      errors { code field }
    }
  }
`

export const UPSERT_CLINIC_SERVICE = /* GraphQL */ `
  mutation UpsertClinicService($input: UpsertClinicServiceInput!) {
    upsertClinicService(input: $input) {
      clinicService { id }
      errors { code field }
    }
  }
`

export const REMOVE_CLINIC_SERVICE = /* GraphQL */ `
  mutation RemoveClinicService($input: RemoveClinicServiceInput!) {
    removeClinicService(input: $input) {
      success
      errors { code }
    }
  }
`

export const RESPOND_MEMBERSHIP = /* GraphQL */ `
  mutation RespondMembership($input: RespondClinicMembershipInput!) {
    respondClinicMembership(input: $input) {
      clinicMembership { id status }
      errors { code }
    }
  }
`

export const REMOVE_MEMBERSHIP = /* GraphQL */ `
  mutation RemoveMembership($input: RemoveClinicMembershipInput!) {
    removeClinicMembership(input: $input) {
      success
      errors { code }
    }
  }
`
