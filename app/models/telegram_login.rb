# frozen_string_literal: true

# One "Войти через Telegram" (site or app), or one staff invite link from the
# panel. The bot confirms it; the browser or app collects the session.
#
# A login carries a secret only the browser or app that started it knows (the
# digest is stored): the token travels in a t.me link that can be forwarded or
# screenshotted, the secret never does, so the link alone signs nobody in. An
# invite has no secret — nobody polls it — and points at the account the panel
# made, so whoever opens it with their Telegram becomes that person.
class TelegramLogin < ApplicationRecord
  LOGIN_TTL = 10.minutes
  INVITE_TTL = 7.days
  TOKEN_FORMAT = /\A[A-Za-z0-9_-]{32}\z/

  belongs_to :user, optional: true

  enum :purpose, { login: 'login', invite: 'invite' }, validate: true
  enum :status, { pending: 'pending', confirmed: 'confirmed', rejected: 'rejected', used: 'used' }, validate: true

  validates :token, format: { with: TOKEN_FORMAT }, uniqueness: true
  validates :poll_secret_digest, presence: true, if: :login?
  validates :user, presence: true, if: :invite?

  def self.start_login!(token:, secret:, client_info: nil, locale: nil)
    raise ArgumentError, 'secret too short' if secret.to_s.length < 32

    create!(purpose: :login, token:, poll_secret_digest: digest(secret), client_info: client_info.to_s.first(200),
            locale: (locale.to_s if %w[ru kk].include?(locale.to_s)), expires_at: LOGIN_TTL.from_now)
  end

  def self.invite!(user)
    create!(purpose: :invite, user:, token: SecureRandom.alphanumeric(32), expires_at: INVITE_TTL.from_now)
  end

  def self.digest(secret)
    OpenSSL::Digest::SHA256.hexdigest(secret.to_s)
  end

  def secret_matches?(secret)
    poll_secret_digest.present? && secret.present? &&
      ActiveSupport::SecurityUtils.secure_compare(poll_secret_digest, self.class.digest(secret))
  end

  def expired?
    expires_at <= Time.current
  end

  def open?
    pending? && !expired?
  end

  # Hands out the confirmed login exactly once, even to two polls at once.
  def claim! # rubocop:disable Naming/PredicateMethod -- it acts; the boolean says whether it did
    self.class.where(id:, status: 'confirmed').update_all(status: 'used', updated_at: Time.current) == 1 # rubocop:disable Rails/SkipsModelValidations
  end

  def deep_link(bot_username)
    "https://t.me/#{bot_username}?start=#{purpose}_#{token}"
  end
end
