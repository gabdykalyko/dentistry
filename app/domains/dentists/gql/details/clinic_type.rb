# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      # One clinic where the dentist works, with the visit price there and the
      # free times for the next week.
      class ClinicType < ::Types::BaseObject
        graphql_name 'DentistAtClinic'

        # A day of the profile shows this many times; the board is asked for
        # one more, to say whether there are others (availableSlots has all).
        PREVIEW_TIMES = 6

        field :id, ID, null: false
        field :name, String, null: false
        field :address, String, null: false
        field :district, String
        field :consultation_price, Integer
        field :has_schedule, Boolean, null: false, resolver_method: :schedule?
        field :slots, [Cards::SlotDayType], null: false
        field :more_times_on, [GraphQL::Types::ISO8601Date], null: false,
                                                             description: 'Days of `slots` with more free times than listed.'
        field :latitude, Float
        field :longitude, Float
        field :city_slug, String, null: false

        def id = object.clinic.id
        def name = object.clinic.name
        def address = object.clinic.address
        def district = object.clinic.district
        def latitude = object.clinic.latitude&.to_f
        def longitude = object.clinic.longitude&.to_f
        def city_slug = object.clinic.city_slug
        delegate :consultation_price, to: :object
        def schedule? = object.bookable_hours.any?
        def slots = board_days.transform_values { |times| times.first(PREVIEW_TIMES) }.to_a
        def more_times_on = board_days.select { |_, times| times.size > PREVIEW_TIMES }.keys

        private

        def board_days = context[:slot_boards].fetch(object.dentist_profile_id).slots_for(object)
      end
    end
  end
end
