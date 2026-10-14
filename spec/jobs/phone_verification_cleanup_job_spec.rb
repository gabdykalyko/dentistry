# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PhoneVerificationCleanupJob do
  def verification(created_at)
    PhoneVerification.create!(phone: '+77015550900', code_digest: PhoneVerification.digest_code('123456'),
                              expires_at: created_at + PhoneVerification::CODE_TTL, created_at:)
  end

  it 'deletes rows older than a day and keeps the rest' do
    old = verification(2.days.ago)
    recent = verification(2.hours.ago)

    described_class.perform_now

    expect(PhoneVerification.exists?(old.id)).to be(false)
    expect(PhoneVerification.exists?(recent.id)).to be(true)
  end
end
