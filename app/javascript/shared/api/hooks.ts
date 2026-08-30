import { api as generatedApi } from '@shared/api/generated/types'

export const api = generatedApi.enhanceEndpoints({
  endpoints: {
    GetCurrentUser: {
      providesTags: ['CurrentUser'],
    },
    GetMyAppointmentRequests: {
      providesTags: ['Appointment'],
    },
    GetIncomingAppointmentRequests: {
      providesTags: ['Appointment'],
    },
    GetMyClinicMemberships: {
      providesTags: ['ClinicMembership'],
    },
    GetClinic: {
      providesTags: (_result, _error, arg) => [
        { type: 'Clinic' as const, id: arg.id },
        'Clinic',
      ],
    },
    GetDentist: {
      providesTags: (_result, _error, arg) => [
        { type: 'Dentist' as const, id: arg.id },
        'Dentist',
      ],
    },
    GetDentists: {
      providesTags: ['Dentist'],
    },
    GetClinics: {
      providesTags: ['Clinic'],
    },
    GetSpecializations: {
      providesTags: ['Specialization'],
    },
    GetServices: {
      providesTags: ['Service'],
    },
    RegisterUser: {
      invalidatesTags: ['CurrentUser', 'ClinicMembership'],
    },
    LoginUser: {
      invalidatesTags: ['CurrentUser', 'ClinicMembership'],
    },
    ResetPassword: {
      invalidatesTags: ['CurrentUser', 'ClinicMembership'],
    },
    LoginWithPhoneCode: {
      invalidatesTags: ['CurrentUser', 'ClinicMembership'],
    },
    LogoutUser: {
      invalidatesTags: ['CurrentUser', 'ClinicMembership'],
    },
    UpsertDentistProfile: {
      invalidatesTags: ['CurrentUser', 'Dentist'],
    },
    CreateClinic: {
      invalidatesTags: ['CurrentUser', 'Clinic'],
    },
    UpdateClinic: {
      invalidatesTags: (_result, _error, arg) => [
        { type: 'Clinic' as const, id: arg.input.id },
        'Clinic',
        'CurrentUser',
      ],
    },
    GetAvailableSlots: {
      providesTags: ['Appointment'],
    },
    RequestPhoneVerification: {
      invalidatesTags: [],
    },
    ConfirmPhoneVerification: {
      invalidatesTags: [],
    },
    CreateAppointmentRequest: {
      invalidatesTags: ['Appointment'],
    },
    UpdateAppointmentStatus: {
      invalidatesTags: ['Appointment'],
    },
    UpsertClinicService: {
      invalidatesTags: (_result, _error, arg) => [
        { type: 'Clinic' as const, id: arg.input.clinicId },
        'Clinic',
        'CurrentUser',
      ],
    },
    RemoveClinicService: {
      invalidatesTags: ['Clinic', 'CurrentUser'],
    },
    RequestClinicMembership: {
      invalidatesTags: ['ClinicMembership', 'Clinic', 'Dentist'],
    },
    InviteDentistToClinic: {
      invalidatesTags: ['ClinicMembership', 'Clinic', 'Dentist'],
    },
    RespondClinicMembership: {
      invalidatesTags: ['ClinicMembership', 'Clinic', 'Dentist'],
    },
    RemoveClinicMembership: {
      invalidatesTags: ['ClinicMembership', 'Clinic', 'Dentist', 'CurrentUser'],
    },
  },
})

export const {
  useRegisterUserMutation,
  useLoginUserMutation,
  useResetPasswordMutation,
  useLoginWithPhoneCodeMutation,
  useLogoutUserMutation,
  useUpsertDentistProfileMutation,
  useCreateClinicMutation,
  useUpdateClinicMutation,
  useCreateAppointmentRequestMutation,
  useGetAvailableSlotsQuery,
  useRequestPhoneVerificationMutation,
  useConfirmPhoneVerificationMutation,
  useUpdateAppointmentStatusMutation,
  useUpsertClinicServiceMutation,
  useRemoveClinicServiceMutation,
  useRequestClinicMembershipMutation,
  useInviteDentistToClinicMutation,
  useRespondClinicMembershipMutation,
  useRemoveClinicMembershipMutation,
  useGetSpecializationsQuery,
  useLazyGetSpecializationsQuery,
  useGetServicesQuery,
  useLazyGetServicesQuery,
  useGetClinicsQuery,
  useLazyGetClinicsQuery,
  useGetDentistsQuery,
  useLazyGetDentistsQuery,
  useGetDentistQuery,
  useLazyGetDentistQuery,
  useGetClinicQuery,
  useLazyGetClinicQuery,
  useGetCurrentUserQuery,
  useLazyGetCurrentUserQuery,
  useGetIncomingAppointmentRequestsQuery,
  useLazyGetIncomingAppointmentRequestsQuery,
  useGetMyAppointmentRequestsQuery,
  useLazyGetMyAppointmentRequestsQuery,
  useGetMyClinicMembershipsQuery,
  useLazyGetMyClinicMembershipsQuery,
} = api
