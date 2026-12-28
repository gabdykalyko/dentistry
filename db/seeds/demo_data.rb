# frozen_string_literal: true

require_relative 'catalogue'
require_relative 'procedure_guides'
require_relative 'demo_data/roster'
require_relative 'demo_data/prices'
require_relative 'demo_data/fill'
require_relative 'demo_data/remove'

# Invented clinics, dentists and patients for the dev/demo deployment:
# `bin/rails demo:fill` and `bin/rails demo:remove` (docs/deployment.md,
# "Demo data").
#
# Both refuse unless DEMO_DATA=on, so they cannot run on the real product by
# accident, and refuse again on a deployment that is open to search engines.
#
# Every demo record that can own others (user, clinic, dentist profile,
# appointment, case) has an id computed from its number, not a random one. That
# is what makes a second run find what the first made, and what lets the
# removal name exactly the demo records and nothing a real person typed.
#
# Nothing here can message anybody: demo accounts have no Telegram, no phone
# and no push device, and appointments are inserted without callbacks.
module DemoData
  Refused = Class.new(StandardError)

  # How far the removal looks for each kind of record: well above what the
  # roster makes, so shrinking the roster later leaves nothing behind.
  ID_RANGE = 1..500

  module_function

  def ensure_allowed!
    unless Rails.configuration.x.demo_data
      raise Refused, 'demo data is allowed only where DEMO_DATA=on is set (the dev/demo server, never the real one)'
    end
    return unless ENV['SEO_INDEXING'] == 'on'

    raise Refused, 'SEO_INDEXING=on: this deployment is open to search engines, so no invented data here'
  end

  def id(kind, number)
    Digest::UUID.uuid_v5(Digest::UUID::OID_NAMESPACE, "stomdoc-demo:#{kind}:#{number}")
  end

  def ids(kind)
    ID_RANGE.map { |number| id(kind, number) }
  end

  def fill!
    ensure_allowed!
    fill = Fill.new
    ActiveRecord::Base.transaction { fill.call }
    # After the commit, each picture on its own: a file is stored only once its
    # record is committed, and a job run at once (development) would look for it
    # earlier and take every other upload down with it.
    Pictures.new.call
    Portfolio.new.call
    fill.summary
  end

  def remove!
    ensure_allowed!
    ActiveRecord::Base.transaction { Remove.new.call }
  end
end
