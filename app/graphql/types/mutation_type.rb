# frozen_string_literal: true

module Types
  class MutationType < Types::BaseObject
    # Auth
    # Beta: signing in is Telegram-only (StartTelegramLogin, then PollTelegramLogin).
    field :start_telegram_login, mutation: Auth::GQL::TelegramLogins::StartMutation
    field :poll_telegram_login, mutation: Auth::GQL::TelegramLogins::PollMutation
    field :logout_user, mutation: Auth::GQL::Users::LogoutMutation
    field :delete_account, mutation: Auth::GQL::Users::DeleteAccountMutation
    field :register_push_device, mutation: Auth::GQL::PushDevices::RegisterMutation
    field :unregister_push_device, mutation: Auth::GQL::PushDevices::UnregisterMutation

    # Public: anyone, signed in or not.
    field :report_review, mutation: Appointments::GQL::Reviews::ReportMutation

    # Signed in: a privacy report hides the case, so it needs an account.
    field :report_case, mutation: Dentists::GQL::CaseReports::ReportMutation

    # Ownership
    field :upsert_dentist_profile, mutation: Dentists::GQL::DentistProfiles::UpsertMutation
    field :add_day_off, mutation: Dentists::GQL::Schedules::AddDayOffMutation
    field :remove_day_off, mutation: Dentists::GQL::Schedules::RemoveDayOffMutation
    field :create_clinic, mutation: Clinics::GQL::Clinics::CreateMutation
    field :update_clinic, mutation: Clinics::GQL::Clinics::UpdateMutation
    field :create_appointment_request, mutation: Appointments::GQL::Appointments::CreateMutation
    field :update_appointment_status, mutation: Appointments::GQL::Appointments::UpdateStatusMutation
    field :create_review, mutation: Appointments::GQL::Reviews::CreateMutation
    field :upsert_clinic_service, mutation: Clinics::GQL::ClinicServices::UpsertMutation
    field :remove_clinic_service, mutation: Clinics::GQL::ClinicServices::RemoveMutation
    field :request_clinic_membership, mutation: Clinics::GQL::ClinicMemberships::RequestMutation
    field :invite_dentist_to_clinic, mutation: Clinics::GQL::ClinicMemberships::InviteMutation
    field :respond_clinic_membership, mutation: Clinics::GQL::ClinicMemberships::RespondMutation
    field :remove_clinic_membership, mutation: Clinics::GQL::ClinicMemberships::RemoveMutation
  end
end
