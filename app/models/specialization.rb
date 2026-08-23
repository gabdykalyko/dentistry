# frozen_string_literal: true

class Specialization < ApplicationRecord
  include Sluggable

  sluggable_from :name

  has_many :dentist_specializations, dependent: :destroy
  has_many :dentist_profiles, through: :dentist_specializations

  validates :name, presence: true, uniqueness: true
end
