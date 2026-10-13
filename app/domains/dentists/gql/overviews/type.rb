# frozen_string_literal: true

module Dentists
  module GQL
    module Overviews
      # How patients see the signed-in dentist, and where their cases stand.
      class Type < ::Types::BaseObject
        graphql_name 'MyDentistOverview'

        RECENT_REVIEWS = 10

        field :full_name, String, null: false
        field :rating_average, Float
        field :reviews_count, Integer, null: false
        field :documents_verified, Boolean, null: false, method: :documents_verified?
        field :tag_counts, [TagCountType], null: false
        field :recent_reviews, [ReviewType], null: false
        field :cases, [CaseType], null: false

        def full_name = object.user.full_name
        def rating_average = object.rating_average&.to_f
        def reviews_count = object.reviews_count.to_i
        def tag_counts = object.reviews.visible.tag_counts
        def recent_reviews = object.reviews.visible.includes(:author).recent_first.limit(RECENT_REVIEWS)
        def cases = object.dentist_cases.includes(:service, :photos).order(created_at: :desc)
      end
    end
  end
end
