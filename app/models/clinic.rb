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

  enum :status, { pending: 'pending', approved: 'approved', rejected: 'rejected' }

  validates :name, presence: true
  validates :city, presence: true
  validates :phone, presence: true
  validates :email, presence: true
  validates :address, presence: true

  scope :approved, -> { where(status: :approved) }
  scope :in_city, ->(city) { where(city: city) }

  def creator
    clinic_admins.order(:created_at).first&.user
  end
end
