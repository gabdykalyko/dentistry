# frozen_string_literal: true

module Types
  # What the app checks on launch. Versions are semver strings; the store links
  # are where "Обновить" goes. All of it comes from the environment, so a
  # breaking API change ships as "raise MOBILE_MIN_VERSION" with no app release.
  class AppConfigType < Types::BaseObject
    graphql_name 'AppConfig'

    field :min_supported_version, String,
          null: false, description: 'Below this the app blocks and asks to update. Raise it only for breaking API changes.'
    field :latest_version, String, null: true, description: 'Below this the app suggests updating, without blocking.'
    field :ios_store_url, String, null: true
    field :android_store_url, String, null: true
  end
end
