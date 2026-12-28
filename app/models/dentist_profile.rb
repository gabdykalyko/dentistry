# frozen_string_literal: true

class DentistProfile < ApplicationRecord
  include WhatsappContact
  include ModerationNotices

  # The languages a dentist can hold an appointment in. Codes, so a filter or
  # the app can use them; the words come from the locale files.
  LANGUAGES = %w[ru kk en].freeze
  # Free text, one item a line: enough for a diploma and a few courses, short
  # enough to read on a phone.
  DETAILS_MAX_LENGTH = 2000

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
  validates :education, :qualifications, length: { maximum: DETAILS_MAX_LENGTH }
  # The app and the site have a sentence for this one (INVALID_YEARS_OF_EXPERIENCE).
  validates :years_of_experience, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  # Unknown codes are dropped rather than refused: the forms only offer the
  # three, and the panel's free-form array should not be able to break a page.
  before_validation { self.languages = (languages || []).map(&:to_s).compact_blank.uniq & LANGUAGES }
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
  # ...and their speciality is one that does it (Service::PERFORMERS).
  scope :offering_service_slug, lambda { |slug|
    offered = joins(clinics: :services).where(services: { slug: slug.to_s.downcase }).distinct
    performers = Service.find_by(slug: slug.to_s.downcase)&.performers
    next offered if performers.nil?

    offered.where(id: DentistSpecialization.joins(:specialization)
                                           .where(specializations: { slug: performers }).select(:dentist_profile_id))
  }
  # Where patients can find them: a working place at an approved clinic.
  scope :in_city_slug, lambda { |slug|
    where(id: ClinicMembership.listed.merge(Clinic.in_city_slug(slug)).select(:dentist_profile_id))
  }
  scope :in_district_slug, lambda { |slug|
    where(id: ClinicMembership.listed.merge(Clinic.in_district_slug(slug)).select(:dentist_profile_id))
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

  # "Высшее: КазНМУ, 2012" and the like, one per line, blanks dropped.
  def education_lines = lines_of(education)

  def qualification_lines = lines_of(qualifications)

  # Languages in a fixed order (ru, kk, en), whatever order they were ticked in.
  def ordered_languages = LANGUAGES & languages

  # Every way a portrait arrives — the dentist's own page, the staff panel —
  # goes through here, so a raw upload with its GPS and file name is never
  # what gets stored. Anything already prepared (a blob, a hash) passes.
  def photo=(attachable)
    attachable = Dentists::Services::DentistPhoto.prepare(attachable) if attachable.respond_to?(:tempfile)
    super
  end

  include DentistFinding

  scope :search, lambda { |query|
    next with_specialization_slug('terapevt') if complaint?(query)

    normalized_query = "%#{sanitize_sql_like(query.to_s.strip)}%"

    # A procedure finds only those who do it, not everyone at a clinic with a
    # price for it.
    doers = Service.where('name ILIKE :query OR category ILIKE :query', query: normalized_query)
                   .flat_map { |service| DentistProfile.unscoped.offering_service_slug(service.slug).ids }

    left_joins(:user, :specializations, :clinics)
      .where(
        <<~SQL.squish, query: normalized_query, doers: doers.uniq, named: DentistProfile.unscoped.named(query).select(:id)
          users.first_name ILIKE :query
          OR users.last_name ILIKE :query
          OR concat_ws(' ', users.first_name, users.last_name) ILIKE :query
          OR concat_ws(' ', users.last_name, users.first_name) ILIKE :query
          OR specializations.name ILIKE :query
          OR clinics.name ILIKE :query
          OR dentist_profiles.id IN (:named)
          OR dentist_profiles.id IN (:doers)
        SQL
      )
      .distinct
  }

  private

  def lines_of(text)
    text.to_s.lines.map(&:strip).compact_blank
  end

  def photo_is_a_photo
    return unless photo.attached?

    errors.add(:photo, :invalid_type) unless PHOTO_TYPES.include?(photo.blob.content_type)
    errors.add(:photo, :too_large) if photo.blob.byte_size > PHOTO_MAX_SIZE
  end
end
