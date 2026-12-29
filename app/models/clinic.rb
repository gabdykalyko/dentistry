# frozen_string_literal: true

class Clinic < ApplicationRecord
  include BareClinicName
  include ClinicOpening
  include WhatsappContact
  include ModerationNotices, ClinicPhone # rubocop:disable Style/MixinGrouping

  has_one_attached :logo
  has_many_attached :photos

  belongs_to :reviewed_by, class_name: 'User', optional: true

  has_many :clinic_admins, dependent: :destroy
  # Only a live seat counts; clinic_admins above destroys the rows.
  has_many :active_clinic_admins, -> { active }, class_name: 'ClinicAdmin', inverse_of: :clinic, dependent: nil
  has_many :admins, through: :active_clinic_admins, source: :user
  has_many :clinic_admin_invitations, dependent: :destroy

  has_many :clinic_branches, dependent: :destroy
  has_many :opening_hours, dependent: :destroy

  has_many :clinic_memberships, dependent: :destroy
  has_many :dentist_profiles, through: :clinic_memberships

  has_many :clinic_services, dependent: :destroy
  has_many :services, through: :clinic_services
  has_many :appointments, dependent: :destroy
  has_many :busy_times, dependent: :destroy
  has_many :days_off, class_name: 'DayOff', dependent: :destroy
  has_many :reviews, as: :reviewable, dependent: :destroy

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  # Cities are plain strings on the clinic, so the slug that appears in landing
  # page URLs is kept alongside them rather than in a separate table.
  before_validation :set_city_slug
  before_validation :set_district_slug

  validates :city_slug, presence: true

  validates :name, presence: true
  validates :city, presence: true
  validates :phone, presence: true
  validates :email, presence: true
  validates :address, presence: true
  validates :latitude, numericality: { in: -90..90 }, allow_nil: true
  validates :longitude, numericality: { in: -180..180 }, allow_nil: true
  validate :coordinates_come_in_pairs

  scope :approved, -> { where(status: :approved) }
  scope :located, -> { where.not(latitude: nil).where.not(longitude: nil) }
  scope :in_city, ->(city) { where(city: city) }
  scope :in_city_slug, ->(slug) { where(city_slug: slug.to_s.downcase) }
  scope :in_district_slug, ->(slug) { where(district_slug: slug.to_s.downcase) }
  scope :open_at, lambda { |time|
    where(id: OpeningHour.covering(time).select(:clinic_id))
  }

  def located? = latitude.present? && longitude.present?

  # "43.238000, 76.945000", the way 2GIS and Google copy a point, for the staff
  # panel: one field to paste into instead of two to get backwards.
  def coordinates
    "#{latitude}, #{longitude}" if located?
  end

  # Accepts "43.238949, 76.945465" and keeps the precision a clinic deserves;
  # anything unreadable is a validation error, not a silent nil.
  def coordinates=(value)
    @coordinates_input = value
    numbers = value.to_s.split(',', 2).map { |part| Float(part.strip, exception: false) }
    self.latitude, self.longitude = value.blank? || numbers.size != 2 || numbers.any?(&:nil?) ? [nil, nil] : numbers
  end

  # City names for the pages that need to show them, keyed by slug.
  def self.cities_by_slug
    approved.distinct.pluck(:city_slug, :city).to_h
  end

  # Districts of one city, keyed by slug. Empty for cities nobody has filled in,
  # and the filter then simply does not appear.
  def self.districts_by_slug(city_slug)
    approved.in_city_slug(city_slug).where.not(district: nil)
            .distinct.pluck(:district_slug, :district).sort_by(&:last).to_h
  end

  def hours_by_weekday
    opening_hours.in_order.group_by(&:weekday)
  end

  def creator
    clinic_admins.order(:created_at).first&.user
  end

  def owners
    User.where(id: clinic_admins.owners.select(:user_id))
  end

  private

  def coordinates_come_in_pairs
    unreadable = @coordinates_input.present? && !located?
    errors.add(:coordinates, :invalid) if unreadable || (latitude.present? ^ longitude.present?)
  end

  def set_city_slug
    self.city_slug = Slug.call(city) if city.present?
  end

  def set_district_slug
    self.district_slug = district.present? ? Slug.call(district) : nil
  end
end
