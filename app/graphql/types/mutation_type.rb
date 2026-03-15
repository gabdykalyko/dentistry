# frozen_string_literal: true

module Types
  class MutationType < Types::BaseObject
    # Auth
    field :register_user, mutation: Auth::GQL::Users::RegisterMutation
    field :login_user, mutation: Auth::GQL::Users::LoginMutation
    field :logout_user, mutation: Auth::GQL::Users::LogoutMutation

    # Ownership
    field :upsert_dentist_profile, mutation: Dentists::GQL::DentistProfiles::UpsertMutation
    field :create_clinic, mutation: Clinics::GQL::Clinics::CreateMutation

    # Moderation
    field :review_dentist_profile, mutation: Dentists::GQL::DentistProfiles::ReviewMutation
    field :review_clinic, mutation: Clinics::GQL::Clinics::ReviewMutation
  end
end
