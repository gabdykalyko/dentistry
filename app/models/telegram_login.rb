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
  # How long after the first answer the same secret gets the sign-in again:
  # a phone coming back from Telegram loses that answer often enough.
  REPEAT_WINDOW = 60.seconds

  belongs_to :user, optional: true

  enum :purpose, { login: 'login', invite: 'invite' }, validate: true
  enum :status, { pending: 'pending', confirmed: 'confirmed', rejected: 'rejected', used: 'used' }, validate: true

  validates :token, format: { with: TOKEN_FORMAT }, uniqueness: true
  validates :poll_secret_digest, presence: true, if: :login?
  validates :user, presence: true, if: :invite?

  # Every sign-in asks for the code, whatever the client is (see
  # docs/decisions.md). Off while installed app builds cannot show one.
  def self.code_required?
    ENV['TELEGRAM_CODE_REQUIRED'] == 'on'
  end

  def self.start_login!(token:, secret:, client_info: nil, locale: nil, match_code: false)
    raise ArgumentError, 'secret too short' if secret.to_s.length < 32

    create!(purpose: :login, token:, poll_secret_digest: digest(secret), client_info: client_info.to_s.first(200),
            locale: (locale.to_s if %w[ru kk].include?(locale.to_s)), match_code:, expires_at: LOGIN_TTL.from_now)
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

  # Number matching: the screen that started the sign-in shows these two
  # digits and the bot offers them among others, so pressing a button on a link
  # somebody sent is not enough. Derived from the token: nothing to store.
  def code
    digest = OpenSSL::HMAC.digest('SHA256', Rails.application.secret_key_base, "telegram-login-code:#{token}")
    (10 + (digest.unpack1('N') % 90)).to_s
  end

  # Nil where the bot asks for a plain confirmation.
  def shown_code
    code if match_code?
  end

  def code_matches?(given)
    ActiveSupport::SecurityUtils.secure_compare(given.to_s, code)
  end

  # What the bot's buttons offer: the right code and two others, shuffled.
  # Derived from the token like the code itself: fresh others on every «Start»
  # would leave the right one as the only number that stays.
  def code_choices
    seed = OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, "telegram-login-choices:#{token}")
    random = Random.new(seed.to_i(16))
    ((10..99).map(&:to_s) - [code]).sample(2, random:).push(code).shuffle(random:)
  end

  def expired?
    expires_at <= Time.current
  end

  def open?
    pending? && !expired?
  end

  # Collects the confirmed login exactly once, even by two polls at once, and
  # only within its ten minutes: a confirmed one nobody collected goes stale.
  def claim! # rubocop:disable Naming/PredicateMethod -- it acts; the boolean says whether it did
    self.class.where(id:, status: 'confirmed').where('expires_at > ?', Time.current)
        .update_all(status: 'used', updated_at: Time.current) == 1 # rubocop:disable Rails/SkipsModelValidations
  end

  # A collected login asked for once more: the answer did not arrive. The
  # secret is the caller's to check, as for the first answer.
  def repeatable?
    login? && used? && updated_at > REPEAT_WINDOW.ago
  end

  # Signing out closes the window: what was collected is not handed out again.
  # Without the digest no secret matches the row.
  def self.end_repeats!(user)
    login.used.where(user:).update_all(poll_secret_digest: nil) # rubocop:disable Rails/SkipsModelValidations
  end

  # The app's token is made from these two, so asking again yields the same
  # token, not a second session, and signing out revokes both answers at once.
  def session_id
    OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, "telegram-login-session:#{id}")
  end

  def collected_at = updated_at

  def deep_link(bot_username)
    "https://t.me/#{bot_username}?start=#{purpose}_#{token}"
  end
end
