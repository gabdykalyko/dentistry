# frozen_string_literal: true

# How long one doctor's procedure takes at one clinic. The clinic sets it; a
# patient who books that procedure is offered only times it fits into. Without
# a row it is half an hour.
class VisitLength < ApplicationRecord
  DEFAULT = Appointment::DEFAULT_MINUTES
  CHOICES = [30, 60, 90, 120, 150, 180, 240].freeze

  belongs_to :clinic_membership
  belongs_to :service

  validates :minutes, inclusion: { in: CHOICES }
  validates :service_id, uniqueness: { scope: :clinic_membership_id }
end
