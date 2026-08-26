# frozen_string_literal: true

require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Dentistry
  class Application < Rails::Application
    config.active_record.query_log_tags_enabled = true
    config.active_record.query_log_tags = [
      # Rails query log tags:
      :application, :controller, :action, :job,
      # GraphQL-Ruby query log tags:
      { current_graphql_operation: -> { GraphQL::Current.operation_name },
        current_graphql_field: -> { GraphQL::Current.field&.path },
        current_dataloader_source: -> { GraphQL::Current.dataloader_source_class } }
    ]
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # The product is Kazakh: every time a patient or a clinic sees is local
    # time. Timestamps stay UTC in the database, only interpretation changes —
    # without this a 09:00 slot means 09:00 UTC, which is 14:00 in Almaty.
    config.time_zone = 'Asia/Almaty'

    # Wall-clock columns must not be shifted by the zone: a schedule's "09:00"
    # means nine in the morning where the clinic stands, not an instant. With
    # :time in this list Rails converted it and a 00:00–23:30 day came out of
    # the database as 19:00–18:30, failing its own check constraint.
    config.active_record.time_zone_aware_types = [:datetime]
  end
end
