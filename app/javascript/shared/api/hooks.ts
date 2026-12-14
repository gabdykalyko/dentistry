import { api as generatedApi } from '@shared/api/generated/types'

// The islands' API: booking, signing in, a dentist and a clinic finding each
// other. Everything behind a login is the app (mobile/, served at /app).
export const api = generatedApi.enhanceEndpoints({
  endpoints: {
    GetAvailableSlots: {
      providesTags: ['Appointment'],
    },
    CreateAppointmentRequest: {
      invalidatesTags: ['Appointment'],
    },
  },
})

export const {
  useStartTelegramLoginMutation,
  usePollTelegramLoginMutation,
  useCreateAppointmentRequestMutation,
  useGetAvailableSlotsQuery,
  useRequestClinicMembershipMutation,
  useInviteDentistToClinicMutation,
} = api
