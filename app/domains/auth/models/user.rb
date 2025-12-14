# frozen_string_literal: true

class User < ApplicationRecord
  has_one_attached :avatar

  has_one :dentist_profile, dependent: :destroy
  has_many :clinic_admins, dependent: :destroy
  has_many :managed_clinics, through: :clinic_admins, source: :clinic

  enum role: { user: 'user', moderator: 'moderator', admin: 'admin' }

  validates :phone, presence: true, uniqueness: true
  validates :email, presence: true, uniqueness: true
  validates :first_name, presence: true

  def dentist?
    dentist_profile.present?
  end

  def clinic_admin?
    clinic_admins.active.any?
  end

  def can_manage_clinic?(clinic)
    clinic_admins.active.exists?(clinic: clinic)
  end
end
