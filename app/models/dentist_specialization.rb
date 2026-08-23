# frozen_string_literal: true

class DentistSpecialization < ApplicationRecord
  belongs_to :dentist_profile
  belongs_to :specialization

  validates :dentist_profile_id, uniqueness: { scope: :specialization_id }
end
