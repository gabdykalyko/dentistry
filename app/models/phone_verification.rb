# frozen_string_literal: true

# A one-time code sent to a phone number, used to prove that whoever submits a
# guest appointment request can actually receive messages on that number.
class PhoneVerification < ApplicationRecord
  CODE_LENGTH = 6
  CODE_TTL = 10.minutes
  MAX_ATTEMPTS = 5
  # How long a confirmed verification stays usable before it has to be redone.
  VERIFIED_TTL = 30.minutes

  validates :phone, :code_digest, :expires_at, presence: true

  scope :for_phone, ->(phone) { where(phone: User.normalize_phone_number(phone)) }
  scope :issued_since, ->(time) { where(created_at: time..) }
  scope :from_ip, ->(ip) { where(request_ip: ip) }
  scope :pending, -> { where(verified_at: nil).where(expires_at: Time.current..) }
  scope :usable, lambda {
    where(consumed_at: nil).where.not(verified_at: nil).where(verified_at: VERIFIED_TTL.ago..)
  }
  scope :recent_first, -> { order(created_at: :desc) }

  def self.generate_code
    format("%0#{CODE_LENGTH}d", SecureRandom.random_number(10**CODE_LENGTH))
  end

  # Codes are hashed with the same settings as passwords: Devise::Encryptor
  # reads pepper and stretches off the class, so the cost stays cheap in test
  # and matches the configured cost everywhere else.
  def self.pepper
    Devise.pepper
  end

  def self.stretches
    Devise.stretches
  end

  def self.digest_code(code)
    Devise::Encryptor.digest(self, code.to_s)
  end

  def code_matches?(code)
    Devise::Encryptor.compare(self.class, code_digest, code.to_s)
  end

  def attempts_left?
    attempts < MAX_ATTEMPTS
  end
end
