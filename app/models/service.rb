# frozen_string_literal: true

class Service < ApplicationRecord
  include Sluggable

  sluggable_from :name

  has_many :service_variants, dependent: :destroy
  has_many :clinic_services, dependent: :destroy
  has_many :dentist_cases, dependent: :nullify

  validates :name, presence: true, uniqueness: true
  validates :category, presence: true

  scope :by_category, ->(category) { where(category: category) }
end
