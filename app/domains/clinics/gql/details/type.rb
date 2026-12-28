# frozen_string_literal: true

module Clinics
  module GQL
    module Details
      # A clinic as the app shows it, in one request: the same things as the
      # site's /clinic/:id — photos, address and map, contacts, hours, prices,
      # its dentists with their free times, reviews.
      class Type < ::Types::BaseObject
        graphql_name 'ClinicDetail'

        RECENT_REVIEWS = 20
        PHOTOS = 4

        field :id, ID, null: false
        field :name, String, null: false
        field :description, String
        field :city, String, null: false
        field :city_slug, String, null: false
        field :district, String
        field :address, String, null: false
        field :latitude, Float
        field :longitude, Float
        field :phone, String, null: false
        field :whatsapp, String, description: 'WhatsApp number as +7XXXXXXXXXX, when the clinic gave one.'
        field :license_number, String
        field :rating_average, Float
        field :reviews_count, Integer, null: false
        field :logo_url, String, description: 'Absolute; null until the clinic adds a logo.'
        field :photo_urls, [String], null: false, description: 'Up to four of its photos, absolute, wide (2:1).'
        field :opening_hours, [HoursType], null: false
        field :branch_names, [String], null: false
        field :services, [::Clinics::GQL::ClinicServices::Type], null: false
        field :dentists, [DentistType], null: false
        field :tag_counts, [::Dentists::GQL::Overviews::TagCountType], null: false
        field :reviews, [::Dentists::GQL::Overviews::ReviewType], null: false

        def latitude = object.latitude&.to_f
        def longitude = object.longitude&.to_f
        def rating_average = object.rating_average&.to_f
        def reviews_count = object.reviews_count.to_i
        def opening_hours = object.opening_hours.sort_by { |hours| [hours.weekday, hours.opens_at] }
        def branch_names = object.clinic_branches.sort_by(&:created_at).map(&:name)
        def services = object.clinic_services.sort_by(&:created_at)
        def tag_counts = object.reviews.visible.tag_counts
        def reviews = object.reviews.visible.includes(:author).recent_first.limit(RECENT_REVIEWS)

        def logo_url
          return unless object.logo.attached?

          edge = PortraitsHelper::PORTRAIT_SIZES.fetch(:medium)
          ImageUrl.url(object.logo.variant(resize_to_limit: [edge, edge], saver: ImageUrl::QUALITY), context[:base_url])
        end

        def photo_urls
          object.photos.attachments.select { |photo| photo.blob.image? }.first(PHOTOS).map do |photo|
            ImageUrl.url(photo.variant(resize_to_fill: [1600, 800], saver: ImageUrl::QUALITY), context[:base_url])
          end
        end

        # The clinic's active dentists, and one board of free times for all of
        # them (two queries), which each dentist's slots read.
        def dentists
          memberships = object.clinic_memberships.active.where(dentist_profile: DentistProfile.approved)
                              .includes(:work_schedules, clinic: :opening_hours, dentist_profile: [:user, :specializations,
                                                                                                   { photo_attachment: :blob }]).to_a
          context[:clinic_slot_board] = ::Appointments::Services::SlotBoard.new(memberships, per_day: 6)
          memberships.sort_by { |membership| membership.dentist_profile.user.full_name }
        end
      end
    end
  end
end
