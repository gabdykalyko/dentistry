# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      # One clinic where the dentist works, with the visit price there and the
      # free times for the next week.
      class ClinicType < ::Types::BaseObject
        graphql_name 'DentistAtClinic'

        field :id, ID, null: false
        field :name, String, null: false
        field :address, String, null: false
        field :district, String
        field :consultation_price, Integer
        field :has_schedule, Boolean, null: false, resolver_method: :schedule?
        field :slots, [Cards::SlotDayType], null: false

        def id = object.clinic.id
        def name = object.clinic.name
        def address = object.clinic.address
        def district = object.clinic.district
        delegate :consultation_price, to: :object
        def schedule? = object.work_schedules.any?
        def slots = context[:slot_boards].fetch(object.dentist_profile_id).slots_for(object).to_a
      end
    end
  end
end
