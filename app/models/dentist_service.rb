# frozen_string_literal: true

# One procedure a dentist does (ProcedureChoice).
class DentistService < ApplicationRecord
  belongs_to :dentist_profile
  belongs_to :service

  validates :service_id, uniqueness: { scope: :dentist_profile_id }
end
