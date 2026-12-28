# frozen_string_literal: true

# A person's name, and the one a doctor asked for that a moderator has not
# decided on yet.
module PendingName
  extend ActiveSupport::Concern

  NO_PENDING_NAME = { pending_first_name: nil, pending_last_name: nil, name_requested_at: nil }.freeze

  def full_name
    [first_name, last_name].compact_blank.join(' ')
  end

  def pending_full_name
    [pending_first_name, pending_last_name].compact_blank.join(' ') if name_requested_at
  end

  # The moderator's answer. Nothing waiting, nothing happens.
  def decide_name!(approve:) # rubocop:disable Naming/PredicateMethod -- it acts; the boolean says whether it did
    return false if name_requested_at.nil?

    name = approve ? { first_name: pending_first_name, last_name: pending_last_name } : {}
    update!(**name, **NO_PENDING_NAME)
    ModerationNoticeJob.perform_later(dentist_profile, approve ? 'name_approved' : 'name_rejected') if dentist_profile
    true
  end
end
