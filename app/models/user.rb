# frozen_string_literal: true

class User < ApplicationRecord
  include BotLanguage

  # Beta: everyone signs in through the Telegram bot (Auth::Services::TelegramUpdate),
  # so nobody types a password; database_authenticatable stays because Devise
  # needs a strategy for the cookie session and the JWT.
  devise :database_authenticatable,
         :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  has_one_attached :avatar

  has_one :dentist_profile, dependent: :destroy
  has_many :clinic_admins, dependent: :destroy
  # Only a live seat counts: a removed or never-accepted admin runs nothing.
  has_many :active_clinic_admins, -> { active }, class_name: 'ClinicAdmin', inverse_of: :user, dependent: nil # clinic_admins destroys them
  has_many :managed_clinics, through: :active_clinic_admins, source: :clinic
  has_many :push_devices, dependent: :destroy
  has_many :appointments, foreign_key: :patient_id, dependent: :destroy, inverse_of: :patient
  has_many :reviews, foreign_key: :author_id, dependent: :destroy, inverse_of: :author

  enum :role, { user: 'user', moderator: 'moderator', admin: 'admin' }

  before_validation :normalize_phone

  # Optional since the beta went Telegram-only; kept for clinics' staff added
  # before that and for a phone coming back at launch. Unique when present.
  validates :phone, uniqueness: true, allow_nil: true,
                    format: { with: /\A\+7\d{10}\z/, message: :invalid_phone_format }
  validates :telegram_id, uniqueness: true, allow_nil: true
  validates :email, uniqueness: true, allow_blank: true
  validates :first_name, presence: true

  # The terms and the consent to processing (Legal), accepted by booking or
  # registering: the buttons that do it say so. Recorded again only when the
  # documents have changed since, so the date stays the one that matters.
  def accept_terms!(now: Time.current)
    return if terms_version == Legal::VERSION

    update_columns(terms_accepted_at: now, terms_version: Legal::VERSION) # rubocop:disable Rails/SkipsModelValidations
  end

  # Every cookie session of this account stops working. Devise keeps the
  # password's salt in the session and checks it on each request; nobody signs
  # in with a password here (it is random and never shown), so a new random one
  # is a change of salt and nothing else. Saved past validations: signing out
  # must not fail on an old record's data.
  def end_web_sessions!
    self.password = Devise.friendly_token(32)
    save!(validate: false)
  end

  def email_required?
    false
  end

  def email_changed?
    false
  end

  # The account behind a Telegram sign-in: found by the Telegram id, or made
  # from what Telegram tells us (name, @username). No password anyone will type.
  def self.find_or_create_from_telegram!(from)
    user = find_by(telegram_id: from['id']) || create!(
      telegram_id: from['id'],
      first_name: from['first_name'].presence || from['username'].presence || 'Telegram',
      last_name: from['last_name'].presence,
      password: Devise.friendly_token(32)
    )
    user.sync_telegram_username!(from['username'])
    user
  end

  # A staff invite (Clinics::Services::StaffOnboarding) accepted in the bot.
  def attach_telegram!(from)
    update!(telegram_id: from['id'])
    sync_telegram_username!(from['username'])
  end

  # The @username as Telegram has it now, on every confirmation from the bot.
  # People change them, and a freed one can be taken by someone else; an
  # invitation for a @username (ClinicAdminInvitation#meant_for?) must reach
  # whoever holds it today. Telegram keeps a username unique at any moment, so
  # an older account that still remembers this one forgets it.
  def sync_telegram_username!(username)
    username = username.presence
    transaction do
      if username
        User.where.not(id:).where('lower(telegram_username) = ?', username.downcase)
            .update_all(telegram_username: nil) # rubocop:disable Rails/SkipsModelValidations
      end
      update_column(:telegram_username, username) unless telegram_username == username # rubocop:disable Rails/SkipsModelValidations
    end
  end

  # A staff invite opened by somebody who already has an account (they booked
  # as a patient first): their account takes over the roles the panel made, and
  # the empty invited account goes. Refused when both are dentists, which staff
  # have to sort out by hand. Returns whether it happened.
  def absorb_invitee!(invitee) # rubocop:disable Naming/PredicateMethod -- it acts; the boolean says whether it did
    return false if invitee.telegram_id.present? || invitee.appointments.exists?
    return false if dentist_profile.present? && invitee.dentist_profile.present?

    transaction do
      invitee.dentist_profile&.update!(user: self)
      invitee.clinic_admins.each do |role|
        clinic_admins.exists?(clinic_id: role.clinic_id) ? role.destroy! : role.update!(user: self)
      end
      invitee.reload.destroy!
    end
    true
  end

  # Where a clinic writes to this person: their @username, or the in-app link
  # Telegram resolves by id when they have none.
  def telegram_url
    return "https://t.me/#{telegram_username}" if telegram_username.present?

    "tg://user?id=#{telegram_id}" if telegram_id.present?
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

  # Has an inbox: a dentist's own requests, or a clinic's.
  def professional?
    dentist? || clinic_admin?
  end

  def can_manage_clinic?(clinic)
    ClinicPolicy.new(self, clinic).manage?
  end

  private

  def normalize_phone
    self.phone = self.class.normalize_phone_number(phone)
  end
end
