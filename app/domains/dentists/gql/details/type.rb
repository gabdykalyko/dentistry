# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      # A dentist's profile as the app shows it: everything a patient decides
      # by, in one request.
      class Type < ::Types::BaseObject
        graphql_name 'DentistDetail'

        RECENT_REVIEWS = 20

        field :id, ID, null: false
        field :full_name, String, null: false
        field :photo_url, String, description: 'Square portrait (800 px), absolute; null until the dentist adds one.'
        field :bio, String
        field :specializations, [String], null: false
        field :years_of_experience, Integer
        field :rating_average, Float
        field :reviews_count, Integer, null: false
        field :documents_verified, Boolean, null: false, resolver_method: :documents_verified?
        field :clinics, [ClinicType], null: false
        field :cases, [CaseType], null: false
        field :tag_counts, [Overviews::TagCountType], null: false
        field :reviews, [Overviews::ReviewType], null: false

        def full_name = object.user.full_name
        def photo_url = ImageUrl.portrait(object, :large, context[:base_url])
        def specializations = object.specializations.map { |item| item.title(context[:locale]) }
        def rating_average = object.rating_average&.to_f
        def reviews_count = object.reviews_count.to_i
        delegate :documents_verified?, to: :object
        def tag_counts = object.reviews.visible.tag_counts
        def reviews = object.reviews.visible.includes(:author).recent_first.limit(RECENT_REVIEWS)

        def clinics
          memberships = object.clinic_memberships.listed.includes(:work_schedules, clinic: :opening_hours).order('clinics.name').to_a
          # One board for the dentist's clinics, which each clinic's slots read.
          (context[:slot_boards] ||= {})[object.id] =
            Appointments::Services::SlotBoard.new(memberships, per_day: ClinicType::PREVIEW_TIMES + 1)
          memberships
        end

        def cases
          object.dentist_cases.approved
                .includes(:service, photos: { image_attachment: :blob })
                .order(completed_at: :desc, created_at: :desc)
        end
      end
    end
  end
end
