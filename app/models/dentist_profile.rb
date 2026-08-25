# frozen_string_literal: true

class DentistProfile < ApplicationRecord
  has_many_attached :certificates

  belongs_to :user
  belongs_to :reviewed_by, class_name: 'User', optional: true

  has_many :dentist_specializations, dependent: :destroy
  has_many :specializations, through: :dentist_specializations

  has_many :clinic_memberships, dependent: :destroy
  has_many :clinics, through: :clinic_memberships

  has_many :dentist_cases, dependent: :destroy
  has_many :appointments, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  validates :user_id, uniqueness: true

  scope :approved, -> { where(status: :approved) }
  scope :pending, -> { where(status: :pending) }
  scope :with_specialization, lambda { |specialization_id|
    joins(:dentist_specializations).where(dentist_specializations: { specialization_id: specialization_id }).distinct
  }
  scope :with_specialization_slug, lambda { |slug|
    joins(:specializations).where(specializations: { slug: slug.to_s.downcase }).distinct
  }
  # Dentists reachable for a procedure: the clinics they work at offer it.
  scope :offering_service_slug, lambda { |slug|
    joins(clinics: :services).where(services: { slug: slug.to_s.downcase }).distinct
  }
  scope :in_city_slug, lambda { |slug|
    joins(:clinics).merge(Clinic.in_city_slug(slug)).distinct
  }
  scope :search, lambda { |query|
    normalized_query = "%#{sanitize_sql_like(query.to_s.strip)}%"

    left_joins(:user, :specializations, clinics: :services)
      .where(
        <<~SQL.squish, query: normalized_query
          users.first_name ILIKE :query
          OR users.last_name ILIKE :query
          OR specializations.name ILIKE :query
          OR clinics.name ILIKE :query
          OR services.name ILIKE :query
          OR services.category ILIKE :query
        SQL
      )
      .distinct
  }
end
