# frozen_string_literal: true

module Types
  class QueryType < Types::BaseObject
    # Session-aware fields
    field :current_user, resolver: Auth::GQL::Users::CurrentResolver
    field :telegram_login_bot, resolver: Auth::GQL::TelegramLogins::BotResolver
    field :incoming_appointment_requests, resolver: Appointments::GQL::Appointments::IncomingResolver
    field :available_slots, resolver: Appointments::GQL::Slots::AvailableResolver
    field :my_appointment_requests, resolver: Appointments::GQL::Appointments::MyResolver
    field :my_clinic_memberships, resolver: Clinics::GQL::ClinicMemberships::MyResolver
    field :my_schedule, resolver: Dentists::GQL::Schedules::MyResolver
    field :my_dentist_overview, resolver: Dentists::GQL::Overviews::MyResolver

    # Moderation
    field :approved_clinics, resolver: Clinics::GQL::Clinics::ApprovedResolver
    field :approved_dentist_profiles, resolver: Dentists::GQL::DentistProfiles::ApprovedResolver

    # Public catalog fields
    field :cities, resolver: Clinics::GQL::Cities::ListResolver
    field :clinic, resolver: Clinics::GQL::Clinics::ShowResolver
    field :clinic_detail, resolver: Clinics::GQL::Details::ShowResolver
    field :clinics, resolver: Clinics::GQL::Clinics::ListResolver
    field :dentist, resolver: Dentists::GQL::DentistProfiles::ShowResolver
    field :dentists, resolver: Dentists::GQL::DentistProfiles::ListResolver
    field :dentist_cards, resolver: Dentists::GQL::Cards::SearchResolver
    field :dentist_detail, resolver: Dentists::GQL::Details::ShowResolver
    field :services, resolver: Clinics::GQL::Services::ListResolver
    field :specializations, resolver: Dentists::GQL::Specializations::ListResolver

    # Client configuration
    field :app_config, Types::AppConfigType, null: false, description: 'Version gate and store links for the app.'
    def app_config
      {
        min_supported_version: ENV.fetch('MOBILE_MIN_VERSION', '1.0.0'),
        latest_version: ENV.fetch('MOBILE_LATEST_VERSION', nil).presence,
        ios_store_url: ENV.fetch('MOBILE_IOS_STORE_URL', nil).presence,
        android_store_url: ENV.fetch('MOBILE_ANDROID_STORE_URL', nil).presence
      }
    end
  end
end
