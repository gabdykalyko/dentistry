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

    # 404 and 500 are rendered by ErrorsController, in the site's style and in
    # the language of the address that failed; public/*.html stay as the
    # fallback for when even that cannot run.
    config.exceptions_app = routes

    # The one switch between "closed to search engines" and "open": with
    # SEO_INDEXING=on pages lose their noindex, robots.txt allows crawling and
    # names the sitemap, and /sitemap.xml exists. Anything else (the default,
    # and the beta) keeps the whole deployment out: robots.txt disallows
    # everything, every page says noindex and the sitemap is a 404.
    # A demo deployment (below) stays closed whatever this says.
    config.x.demo_data = ENV['DEMO_DATA'] == 'on'
    # Clinics may write in patients by hand, name and phone. Real people's only
    # on a server in Kazakhstan, so off unless said; with DEMO_DATA=on it is for
    # demo clinics alone (Appointments::Services::PatientEntry).
    config.x.patient_entry = ENV['PATIENT_ENTRY'] == 'on'
    config.x.indexing = ENV['SEO_INDEXING'] == 'on' && !config.x.demo_data
    config.x.noindex = !config.x.indexing

    # DEMO_DATA=on says this deployment holds invented clinics and dentists:
    # every page says so (shared/_demo_notice) and `bin/rails demo:fill` and
    # `demo:remove` are allowed to run (db/seeds/demo_data.rb). Set above.

    # Wall-clock columns must not be shifted by the zone: a schedule's "09:00"
    # means nine in the morning where the clinic stands, not an instant. With
    # :time in this list Rails converted it and a 00:00–23:30 day came out of
    # the database as 19:00–18:30, failing its own check constraint.
    config.active_record.time_zone_aware_types = [:datetime]

    # Every table keys by UUID. Without this, framework generators (Active
    # Storage's, once) create integer foreign keys that silently truncate one.
    config.generators do |generators|
      generators.orm :active_record, primary_key_type: :uuid
    end

    # Russian is what the country reads and what these pages are written in;
    # Kazakh is the second state language and lives behind a /kk prefix, so
    # every Russian URL already linked to and indexed stays exactly as it is.
    # Anything Kazakh has not got yet falls back to Russian — a patient sees a
    # Russian sentence, never a translation key.
    # :en is here for the Avo staff panel, which ships its own English strings.
    # The public site offers only the two in ApplicationController::PUBLIC_LOCALES.
    config.i18n.available_locales = %i[ru kk en]
    config.i18n.default_locale = :ru
    config.i18n.fallbacks = [:ru]
  end
end
