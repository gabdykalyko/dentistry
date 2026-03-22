# frozen_string_literal: true

module Types
  class QueryType < Types::BaseObject
    # Relay support
    field :node, Types::NodeType, null: true, description: 'Fetches an object given its ID.' do
      argument :id, ID, required: true, description: 'ID of the object.'
    end

    def node(id:)
      context.schema.object_from_id(id, context)
    end

    field :nodes, [Types::NodeType, { null: true }], null: true,
                                                     description: 'Fetches a list of objects given a list of IDs.' do
      argument :ids, [ID], required: true, description: 'IDs of the objects.'
    end

    def nodes(ids:)
      ids.map { |id| context.schema.object_from_id(id, context) }
    end

    # Session-aware fields
    field :current_user, resolver: Auth::GQL::Users::CurrentResolver
    field :incoming_appointment_requests, resolver: Appointments::GQL::Appointments::IncomingResolver
    field :my_appointment_requests, resolver: Appointments::GQL::Appointments::MyResolver
    field :my_clinic_memberships, resolver: Clinics::GQL::ClinicMemberships::MyResolver

    # Moderation
    field :approved_clinics, resolver: Clinics::GQL::Clinics::ApprovedResolver
    field :approved_dentist_profiles, resolver: Dentists::GQL::DentistProfiles::ApprovedResolver
    field :pending_clinics, resolver: Clinics::GQL::Clinics::PendingResolver
    field :pending_dentist_profiles, resolver: Dentists::GQL::DentistProfiles::PendingResolver

    # Public catalog fields
    field :clinic, resolver: Clinics::GQL::Clinics::ShowResolver
    field :clinics, resolver: Clinics::GQL::Clinics::ListResolver
    field :dentist, resolver: Dentists::GQL::DentistProfiles::ShowResolver
    field :dentists, resolver: Dentists::GQL::DentistProfiles::ListResolver
    field :services, resolver: Clinics::GQL::Services::ListResolver
    field :specializations, resolver: Dentists::GQL::Specializations::ListResolver
  end
end
