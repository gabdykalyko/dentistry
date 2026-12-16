# frozen_string_literal: true

# An invitation to run a clinic as its admin: a link an owner or admin of the
# clinic shares, accepted by whoever opens it signed in (or, when it names a
# Telegram @username, only by that person). The link's secret is shown once;
# only its digest is kept. Good for a week and for one acceptance.
class ClinicAdminInvitation < ApplicationRecord
  LIFETIME = 7.days
  USERNAME = /\A[A-Za-z0-9_]{5,32}\z/

  belongs_to :clinic
  belongs_to :created_by, class_name: 'User', optional: true
  belongs_to :accepted_by, class_name: 'User', optional: true
  belongs_to :revoked_by, class_name: 'User', optional: true

  attr_reader :token

  before_validation :normalize_username

  validates :token_digest, presence: true
  validates :expires_at, presence: true
  validates :telegram_username, format: { with: USERNAME }, allow_nil: true

  scope :open, -> { where(accepted_at: nil, revoked_at: nil).where('expires_at > ?', Time.current) }

  def self.digest(token) = Digest::SHA256.hexdigest(token.to_s)

  def self.for_token(token)
    return nil if token.blank?

    find_by(token_digest: digest(token))
  end

  # A new invitation with a fresh secret, readable from #token until the
  # record is reloaded.
  def self.issue!(clinic:, by:, telegram_username: nil)
    token = SecureRandom.urlsafe_base64(24)
    create!(clinic:, created_by: by, telegram_username:, token_digest: digest(token),
            expires_at: LIFETIME.from_now).tap { |invitation| invitation.instance_variable_set(:@token, token) }
  end

  def expired? = expires_at <= Time.current
  def accepted? = accepted_at.present?
  def revoked? = revoked_at.present?
  def open? = !accepted? && !revoked? && !expired?

  # An invitation speaks for the person who made it, so it is only as good as
  # their seat: one made by an admin who has since been taken off (or whose
  # account is gone) grants nothing, even if it was never revoked by hand.
  def issuer_runs_clinic? = created_by.present? && ClinicPolicy.new(created_by, clinic).manage?

  # Cannot be accepted any more, whatever the clock says.
  def closed? = accepted? || revoked? || !issuer_runs_clinic?

  # Whether this person may accept it: anyone signed in, or only the named
  # @username (Telegram usernames are case-insensitive).
  def meant_for?(user)
    telegram_username.nil? || user.telegram_username.to_s.casecmp?(telegram_username)
  end

  private

  def normalize_username
    self.telegram_username = telegram_username.to_s.strip.delete_prefix('@').presence
  end
end
