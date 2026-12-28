# frozen_string_literal: true

class DentistSpecialization < ApplicationRecord
  belongs_to :dentist_profile
  belongs_to :specialization

  # An unconfirmed list of procedures follows the specialities.
  after_create -> { dentist_profile.suggest_procedures! }
  after_destroy -> { dentist_profile.suggest_procedures! }, unless: :destroyed_by_association

  validates :dentist_profile_id, uniqueness: { scope: :specialization_id }
end
