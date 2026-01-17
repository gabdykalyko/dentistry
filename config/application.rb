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
    config.load_defaults 7.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # DDD: Load models from domains (collapsed - no Models:: namespace)
    config.autoload_paths += Rails.root.glob('app/domains/*/models')
    config.eager_load_paths += Rails.root.glob('app/domains/*/models')

    # GQL: Add app/domains to autoload so Zeitwerk finds Auth::GQL::Users::Type
    # from path app/domains/auth/gql/users/type.rb
    config.autoload_paths << Rails.root.join('app/domains')
    config.eager_load_paths << Rails.root.join('app/domains')
  end
end
