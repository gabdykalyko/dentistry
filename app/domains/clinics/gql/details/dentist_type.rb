# frozen_string_literal: true

module Clinics
  module GQL
    module Details
      # A dentist on a clinic's page: who, the visit price here, and the next
      # free times here, to book from the clinic's page as the site does.
      class DentistType < ::Types::BaseObject
        graphql_name 'ClinicDentist'

        field :id, ID, null: false
        field :full_name, String, null: false
        field :photo_url, String, description: 'Square portrait (400 px), absolute; null until the dentist adds one.'
        field :specializations, [String], null: false
        field :years_of_experience, Integer
        field :rating_average, Float
        field :reviews_count, Integer, null: false
        field :consultation_price, Integer, description: 'A visit to this dentist at this clinic, in tenge.'
        field :has_schedule, Boolean, null: false, resolver_method: :schedule?
        field :slots, [::Dentists::GQL::Cards::SlotDayType], null: false

        def id = object.dentist_profile.id
        def full_name = object.dentist_profile.user.full_name
        def photo_url = ImageUrl.portrait(object.dentist_profile, :medium, context[:base_url])
        def specializations = object.dentist_profile.specializations.map { |item| item.title(context[:locale]) }
        def years_of_experience = object.dentist_profile.years_of_experience
        def rating_average = object.dentist_profile.rating_average&.to_f
        def reviews_count = object.dentist_profile.reviews_count.to_i
        delegate :consultation_price, to: :object
        def schedule? = object.bookable_hours.any?
        def slots = context.fetch(:clinic_slot_board).slots_for(object).to_a
      end
    end
  end
end
