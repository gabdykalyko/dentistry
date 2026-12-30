# frozen_string_literal: true

module Dentists
  module GQL
    module Cards
      # One dentist on a search page, as the app shows it.
      class Type < ::Types::BaseObject
        graphql_name 'DentistCard'

        field :id, ID, null: false
        field :full_name, String, null: false
        field :photo_url, String, description: 'Square portrait (400 px), absolute; null until the dentist adds one.'
        field :specializations, [String], null: false
        field :years_of_experience, Integer
        field :rating_average, Float
        field :reviews_count, Integer, null: false
        field :documents_verified, Boolean, null: false, resolver_method: :documents_verified?
        field :cases_count, Integer, null: false
        field :price_from, Float, description: 'The visit, or the procedure searched for.'
        field :price_to, Float
        field :clinic, CardClinicType
        field :slots, [SlotDayType], null: false
        field :distance_km, Float, description: 'From the point searched near, to this card\'s clinic.'

        def id = object.dentist.id
        def full_name = object.dentist.user.full_name
        def photo_url = ImageUrl.portrait(object.dentist, :medium, context[:base_url])
        def specializations = object.dentist.specializations.map { |item| item.title(context[:locale]) }
        def years_of_experience = object.dentist.years_of_experience
        def rating_average = object.dentist.rating_average&.to_f
        def reviews_count = object.dentist.reviews_count.to_i
        def documents_verified? = object.dentist.documents_verified?
        def cases_count = object.case_count
        def price_from = object.price_from&.to_f
        def price_to = object.price_to&.to_f
        def clinic = object.membership&.clinic
        def distance_km = object.distance_km&.round(2)
      end
    end
  end
end
