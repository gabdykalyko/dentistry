# frozen_string_literal: true

module Clinics
  module GQL
    module Clinics
      class Type < ::Types::BaseObject
        include GraphqlAuthentication

        graphql_name 'Clinic'

        field :id, ID, null: false
        field :name, String, null: false
        field :description, String
        field :address, String, null: false
        field :city, String, null: false
        field :city_slug, String, null: false
        field :latitude, Float
        field :longitude, Float
        field :phone, String, null: false
        field :email, String, null: false
        field :whatsapp, String, description: 'WhatsApp number as +7XXXXXXXXXX, when the clinic gave one.'
        field :status, String, null: false
        field :rejection_reason, String, description: 'Why moderation refused it; only for those who run the clinic.'
        field :dentists, [Dentists::GQL::DentistProfiles::Type], null: false
        field :branch_names, [String], null: false
        field :services, [::Clinics::GQL::ClinicServices::Type], null: false

        field :created_at, GraphQL::Types::ISO8601DateTime, null: false
        field :updated_at, GraphQL::Types::ISO8601DateTime, null: false

        def rejection_reason
          object.rejection_reason if object.rejected? && current_user&.can_manage_clinic?(object)
        end

        def latitude = object.latitude&.to_f
        def longitude = object.longitude&.to_f

        # Those who run the clinic see everyone on the team; anyone else only
        # the dentists a moderator approved.
        def dentists
          memberships = object.clinic_memberships.active.includes(dentist_profile: :user)
          memberships = memberships.where(dentist_profile: DentistProfile.approved) unless current_user&.can_manage_clinic?(object)
          memberships.map(&:dentist_profile)
        end

        def branch_names
          object.clinic_branches.order(:created_at).pluck(:name)
        end

        def services
          object.clinic_services
                .includes(:service_variant, service: :service_variants)
                .order(created_at: :asc)
        end
      end
    end
  end
end
