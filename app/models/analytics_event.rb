# frozen_string_literal: true

# One step of the booking funnel, counted:
#
#   search → slot_opened → code_sent → request_created → request_answered
#
# The vocabulary is closed. Every event and every property it may carry is
# listed in EVENTS; anything else raises, so a typo fails a test instead of
# quietly becoming a new event nobody charts. And nothing in it identifies a
# person: no user id, no phone, no name, no free text — counts and categories
# only. That is what lets it live in our own database without being one more
# copy of personal data, and what would let it go to an outside tool later
# without a second privacy review.
#
# Tracking never breaks the request it describes: a failed insert is reported
# and dropped.
class AnalyticsEvent < ApplicationRecord
  EVENTS = {
    # A list of dentists was shown: the site's lists and procedure pages, the
    # app's search.
    'search' => %w[city specialization service with_query near sort page],
    # A free time was tapped and the booking form opened. Client-side only
    # (EventsController), because the site's dialog opens without a request.
    'slot_opened' => %w[],
    # A one-time code went out.
    'code_sent' => %w[channel],
    # A request reached the clinic.
    'request_created' => %w[signed_in],
    # The clinic or dentist answered.
    'request_answered' => %w[status hours],
    # «Написать в WhatsApp» was pressed: the other way to a clinic, outside
    # the request funnel. Client-side only, like slot_opened.
    'whatsapp_opened' => %w[]
  }.freeze

  SOURCES = %w[web app].freeze

  validates :name, inclusion: { in: EVENTS.keys }
  validates :source, inclusion: { in: SOURCES }, allow_nil: true

  scope :since, ->(time) { where(created_at: time..) }

  def self.track(name, source: nil, **properties)
    name = name.to_s
    allowed = EVENTS.fetch(name) { raise ArgumentError, "Unknown analytics event: #{name}" }
    unknown = properties.keys.map(&:to_s) - allowed
    raise ArgumentError, "#{name} does not carry #{unknown.join(', ')}" if unknown.any?

    create!(name:, source:, properties: properties.compact)
  rescue ActiveRecord::ActiveRecordError => e
    Rails.error.report(e, handled: true)
    nil
  end

  # The request that is being described: the app sends a header the site
  # never does.
  def self.source_of(request)
    request.headers['X-Dentistry-Client'].present? || request.authorization.to_s.start_with?('Bearer ') ? 'app' : 'web'
  end
end
