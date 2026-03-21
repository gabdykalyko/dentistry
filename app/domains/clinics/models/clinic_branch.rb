# frozen_string_literal: true

class ClinicBranch < ApplicationRecord
  belongs_to :clinic

  has_many :clinic_memberships, dependent: :nullify
  has_many :appointments, dependent: :nullify

  validates :name, presence: true
  validates :address, presence: true
  validates :city, presence: true
  validates :phone, presence: true
end
