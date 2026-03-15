import { api as generatedApi } from '@shared/api/generated/types'

export const api = generatedApi.enhanceEndpoints({
  endpoints: {
    GetCurrentUser: {
      providesTags: ['CurrentUser'],
    },
    GetMyClinicMemberships: {
      providesTags: ['ClinicMembership'],
    },
    GetModerationQueue: {
      providesTags: ['ModerationQueue'],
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
    LogoutUser: {
      invalidatesTags: ['CurrentUser', 'ClinicMembership'],
    },
    UpsertDentistProfile: {
      invalidatesTags: ['CurrentUser', 'Dentist', 'ModerationQueue'],
    },
    CreateClinic: {
      invalidatesTags: ['CurrentUser', 'Clinic', 'ModerationQueue'],
    },
    UpdateClinic: {
      invalidatesTags: (_result, _error, arg) => [
        { type: 'Clinic' as const, id: arg.input.id },
        'Clinic',
        'CurrentUser',
      ],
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
    ReviewDentistProfile: {
      invalidatesTags: ['ModerationQueue', 'Dentist'],
    },
    ReviewClinic: {
      invalidatesTags: ['ModerationQueue', 'Clinic'],
    },
  },
})

export const {
  useRegisterUserMutation,
  useLoginUserMutation,
  useLogoutUserMutation,
  useUpsertDentistProfileMutation,
  useCreateClinicMutation,
  useUpdateClinicMutation,
  useUpsertClinicServiceMutation,
  useRemoveClinicServiceMutation,
  useRequestClinicMembershipMutation,
  useInviteDentistToClinicMutation,
  useRespondClinicMembershipMutation,
  useRemoveClinicMembershipMutation,
  useReviewDentistProfileMutation,
  useReviewClinicMutation,
  useGetSpecializationsQuery,
  useLazyGetSpecializationsQuery,
  useGetServicesQuery,
  useLazyGetServicesQuery,
  useGetDentistsQuery,
  useLazyGetDentistsQuery,
  useGetDentistQuery,
  useLazyGetDentistQuery,
  useGetClinicQuery,
  useLazyGetClinicQuery,
  useGetCurrentUserQuery,
  useLazyGetCurrentUserQuery,
  useGetMyClinicMembershipsQuery,
  useLazyGetMyClinicMembershipsQuery,
  useGetModerationQueueQuery,
  useLazyGetModerationQueueQuery,
} = api
