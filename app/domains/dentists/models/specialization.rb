# frozen_string_literal: true

class Specialization < ApplicationRecord
  has_many :dentist_specializations, dependent: :destroy
  has_many :dentist_profiles, through: :dentist_specializations

  validates :name, presence: true, uniqueness: true
end
