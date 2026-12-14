# frozen_string_literal: true

class DentistProfile < ApplicationRecord
  PHOTO_TYPES = CasePhoto::CONTENT_TYPES
  PHOTO_MAX_SIZE = CasePhoto::MAX_SIZE

  has_many_attached :certificates
  # The face on every card and on the profile. Always stored cleaned and
  # cropped (Dentists::Services::DentistPhoto): see #photo= below.
  has_one_attached :photo

  belongs_to :user
  belongs_to :reviewed_by, class_name: 'User', optional: true
  belongs_to :documents_verified_by, class_name: 'User', optional: true

  has_many :dentist_specializations, dependent: :destroy
  has_many :specializations, through: :dentist_specializations

  has_many :clinic_memberships, dependent: :destroy
  has_many :clinics, through: :clinic_memberships

  has_many :dentist_cases, dependent: :destroy
  has_many :days_off, class_name: 'DayOff', dependent: :destroy
  has_many :appointments, dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  validates :user_id, uniqueness: true
  validate :photo_is_a_photo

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
  scope :in_district_slug, lambda { |slug|
    joins(:clinics).merge(Clinic.in_district_slug(slug)).distinct
  }
  # Columns are table-qualified: the search and filter scopes join clinics and
  # specializations, which have columns of the same name, and an unqualified
  # order clause then fails as ambiguous.
  SORTS = {
    'rating' => 'dentist_profiles.rating_average DESC NULLS LAST, dentist_profiles.reviews_count DESC',
    'price' => 'dentist_profiles.consultation_price_from ASC NULLS LAST',
    'experience' => 'dentist_profiles.years_of_experience DESC NULLS LAST'
  }.freeze
  DEFAULT_SORT = 'dentist_profiles.updated_at DESC'

  # The key is looked up in a whitelist, never interpolated: an order clause
  # built from user input is how a filter becomes an injection.
  scope :sorted_by, lambda { |key|
    order(Arel.sql(SORTS.fetch(key.to_s, DEFAULT_SORT)))
  }

  def documents_verified?
    documents_verified_at.present?
  end

  # Every way a portrait arrives — the dentist's own page, the staff panel —
  # goes through here, so a raw upload with its GPS and file name is never
  # what gets stored. Anything already prepared (a blob, a hash) passes.
  def photo=(attachable)
    attachable = Dentists::Services::DentistPhoto.prepare(attachable) if attachable.respond_to?(:tempfile)
    super
  end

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

  private

  def photo_is_a_photo
    return unless photo.attached?

    errors.add(:photo, :invalid_type) unless PHOTO_TYPES.include?(photo.blob.content_type)
    errors.add(:photo, :too_large) if photo.blob.byte_size > PHOTO_MAX_SIZE
  end
end
