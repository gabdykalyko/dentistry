# frozen_string_literal: true

class User < ApplicationRecord
  # No :recoverable — the password reset runs on a one-time code to the phone
  # (Auth::GQL::Users::ResetPasswordMutation), because email is optional in
  # this product and nothing delivers mail.
  devise :database_authenticatable, :registerable,
         :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  has_one_attached :avatar

  has_one :dentist_profile, dependent: :destroy
  has_many :clinic_admins, dependent: :destroy
  has_many :managed_clinics, through: :clinic_admins, source: :clinic
  has_many :push_devices, dependent: :destroy
  has_many :appointments, foreign_key: :patient_id, dependent: :destroy, inverse_of: :patient
  has_many :reviews, foreign_key: :author_id, dependent: :destroy, inverse_of: :author

  enum :role, { user: 'user', moderator: 'moderator', admin: 'admin' }

  before_validation :normalize_phone

  validates :phone, presence: true, uniqueness: true,
                    format: { with: /\A\+7\d{10}\z/, message: :invalid_phone_format }
  # Optional: a patient created from a booking has proved a phone number and
  # nothing else. Still unique when it is there.
  validates :email, uniqueness: true, allow_blank: true
  validates :first_name, presence: true

  # The terms and the consent to processing (Legal), accepted by booking or
  # registering: the buttons that do it say so. Recorded again only when the
  # documents have changed since, so the date stays the one that matters.
  def accept_terms!(now: Time.current)
    return if terms_version == Legal::VERSION

    update_columns(terms_accepted_at: now, terms_version: Legal::VERSION) # rubocop:disable Rails/SkipsModelValidations
  end

  def email_required?
    false
  end

  def email_changed?
    false
  end

  # The account a patient gets by booking. No password they will ever type — the
  # way back in is another one-time code to the same phone — and no email, which
  # is the whole reason that column became optional.
  #
  # Called only after the phone has been verified; nothing here proves identity
  # on its own.
  def self.find_or_create_patient_by_phone!(phone:, name:)
    normalized = normalize_phone_number(phone)
    existing = find_by(phone: normalized)
    return existing if existing

    create!(
      phone: normalized,
      first_name: name,
      phone_verified: true,
      password: Devise.friendly_token(32)
    )
  end

  def self.find_for_database_authentication(warden_conditions)
    phone = normalize_phone_number(warden_conditions[:phone])
    find_by(phone: phone)
  end

  def self.normalize_phone_number(phone)
    return nil if phone.blank?

    digits = phone.gsub(/\D/, '')
    return "+7#{digits}" if digits.length == 10
    return "+7#{digits[1..]}" if digits.length == 11 && digits.start_with?('8')
    return "+#{digits[-11..]}" if digits.length == 12 && digits.start_with?('7')

    "+#{digits}"
  end

  def full_name
    [first_name, last_name].compact_blank.join(' ')
  end

  def dentist?
    dentist_profile.present?
  end

  def clinic_admin?
    clinic_admins.active.any?
  end

  def can_manage_clinic?(clinic)
    clinic_admins.active.exists?(clinic: clinic)
  end

  private

  def normalize_phone
    self.phone = self.class.normalize_phone_number(phone)
  end
end
