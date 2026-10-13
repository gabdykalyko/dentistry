# frozen_string_literal: true

module Dentists
  module GQL
    module Details
      # A case photo for the app, as absolute URLs: the app has no page to
      # resolve a relative one against. Sizes match the site's.
      class PhotoType < ::Types::BaseObject
        graphql_name 'CasePhotoImage'

        field :stage, String, null: false
        field :view, String, null: false
        field :thumb_url, String, null: false
        field :large_url, String, null: false

        def thumb_url = url(800)
        def large_url = url(1600)

        private

        def url(edge)
          variant = object.image.variant(resize_to_limit: [edge, edge], saver: { strip: true, quality: 82 })
          Rails.application.routes.url_helpers.rails_representation_url(variant, host: context[:base_url])
        end
      end
    end
  end
end
