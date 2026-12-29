# frozen_string_literal: true

# A dentist is one person: their visits and their «занято» never overlap.
# Visits among themselves are held apart by a constraint in the database, and so
# are busy times; between the two tables no constraint is possible, so whoever
# takes a dentist's time, from whatever code, first takes that dentist's lock
# and then looks at what is already there. Of two at once exactly one is saved.
module DentistTime
  extend ActiveSupport::Concern

  included do
    before_save :hold_dentist_time, if: :takes_dentist_time?
  end

  # Whoever holds it decides alone about this dentist's time. Released when the
  # transaction ends, so there has to be one.
  def self.hold(dentist_profile_id)
    ActiveRecord::Base.connection.exec_query('SELECT pg_advisory_xact_lock(hashtextextended($1, 0))::text', 'dentist time',
                                             [dentist_profile_id.to_s])
  end

  private

  def hold_dentist_time
    DentistTime.hold(dentist_profile_id)
    return unless dentist_time_taken?

    errors.add(time_attribute, :taken)
    throw :abort
  end
end
