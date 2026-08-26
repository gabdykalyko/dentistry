# frozen_string_literal: true

class Clinic < ApplicationRecord
  has_one_attached :logo
  has_many_attached :photos

  belongs_to :reviewed_by, class_name: 'User', optional: true

  has_many :clinic_admins, dependent: :destroy
  has_many :admins, through: :clinic_admins, source: :user

  has_many :clinic_branches, dependent: :destroy

  has_many :clinic_memberships, dependent: :destroy
  has_many :dentist_profiles, through: :clinic_memberships

  has_many :clinic_services, dependent: :destroy
  has_many :services, through: :clinic_services
  has_many :appointments, dependent: :destroy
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

  scope :approved, -> { where(status: :approved) }
  scope :in_city, ->(city) { where(city: city) }
  scope :in_city_slug, ->(slug) { where(city_slug: slug.to_s.downcase) }
  scope :in_district_slug, ->(slug) { where(district_slug: slug.to_s.downcase) }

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

  def creator
    clinic_admins.order(:created_at).first&.user
  end

  private

  def set_city_slug
    self.city_slug = Slug.call(city) if city.present?
  end

  def set_district_slug
    self.district_slug = district.present? ? Slug.call(district) : nil
  end
end
