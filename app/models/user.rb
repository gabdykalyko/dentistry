# frozen_string_literal: true

class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  has_one_attached :avatar

  has_one :dentist_profile, dependent: :destroy
  has_many :clinic_admins, dependent: :destroy
  has_many :managed_clinics, through: :clinic_admins, source: :clinic
  has_many :appointments, foreign_key: :patient_id, dependent: :destroy, inverse_of: :patient
  has_many :reviews, foreign_key: :author_id, dependent: :destroy, inverse_of: :author

  enum :role, { user: 'user', moderator: 'moderator', admin: 'admin' }

  before_validation :normalize_phone

  validates :phone, presence: true, uniqueness: true,
                    format: { with: /\A\+7\d{10}\z/, message: :invalid_phone_format }
  validates :email, presence: true, uniqueness: true
  validates :first_name, presence: true

  def email_required?
    false
  end

  def email_changed?
    false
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
