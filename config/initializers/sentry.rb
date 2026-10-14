# frozen_string_literal: true

# Error tracking, silent until someone hands it a DSN.
#
# Nothing is deployed yet, so today that is nobody and the app must not care —
# no DSN, no client, no network calls, nothing to configure to work on this
# locally. Wiring it now means switching it on at deploy is one environment
# variable rather than a code change made in a hurry after the first outage.
return if ENV['SENTRY_DSN'].blank?

Sentry.init do |config|
  config.dsn = ENV.fetch('SENTRY_DSN')
  config.environment = Rails.env

  # Which build an error came from, so Sentry can say "first seen in this
  # release" and a regression points at a deploy. Coolify passes the commit as
  # SOURCE_COMMIT (the Dockerfile bakes it in); SENTRY_RELEASE wins if set.
  # Without either, Sentry falls back to guessing, which in a container finds
  # nothing.
  release = ENV['SENTRY_RELEASE'].presence || ENV['SOURCE_COMMIT'].presence
  config.release = release if release
  config.breadcrumbs_logger = %i[active_support_logger]

  # People sign in with a phone number here, so "default PII" means handing a
  # third party the identifier this whole account system is keyed on.
  config.send_default_pii = false

  # ActiveRecord::RecordNotFound is on Sentry's own ignore list, which matters
  # more here than in most apps: the public controllers raise it deliberately to
  # turn an unknown city or specialization slug into a 404.

  # A failed job is reported together with its arguments, and this app's one job
  # carries a live one-time code to a phone. Until an SMS provider is wired up
  # every send in production fails on purpose, so without this line every code
  # issued would be posted to a third party. Nothing is lost by dropping them:
  # the job class, the error and job_id are enough to find the row.
  config.before_send = lambda do |event, _hint|
    extra = event.extra
    extra[:arguments] = '[filtered]' if extra.is_a?(Hash) && extra.key?(:arguments)
    event
  end
end
