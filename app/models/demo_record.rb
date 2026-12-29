# frozen_string_literal: true

# The ids of invented records (db/seeds/demo_data.rb) are computed from their
# number, so the running site can tell a demo clinic from a real one without a
# mark anybody could set by hand.
module DemoRecord
  # Well above what the roster makes, so shrinking it later leaves nothing
  # behind.
  ID_RANGE = 1..500

  module_function

  def id(kind, number)
    Digest::UUID.uuid_v5(Digest::UUID::OID_NAMESPACE, "stomdoc-demo:#{kind}:#{number}")
  end

  def ids(kind)
    ID_RANGE.map { |number| id(kind, number) }
  end

  def clinic?(clinic)
    (@clinic_ids ||= ids(:clinic).to_set).include?(clinic.id)
  end
end
