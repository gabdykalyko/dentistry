# frozen_string_literal: true

class DentistCase < ApplicationRecord
  has_many_attached :photos

  belongs_to :dentist_profile
  belongs_to :reviewed_by, class_name: 'User', optional: true

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  validates :title, presence: true

  scope :approved, -> { where(status: :approved) }
end
