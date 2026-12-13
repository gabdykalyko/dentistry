# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Clinics::Services::StaffOnboarding do
  let(:staff) do
    User.create!(phone: '+77030001201', first_name: 'Мод', role: :admin, password: 'password123',
                 password_confirmation: 'password123')
  end
  let(:clinic) do
    Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030001202',
                   email: 'onboarding@example.com', status: :approved)
  end

  def onboard(role:, first_name: 'Айгуль', last_name: 'Серик')
    described_class.new(clinic:, first_name:, last_name:, role:, by: staff).call
  end

  it 'puts a dentist on the site: an approved profile and a membership confirmed on both sides' do
    result = onboard(role: 'dentist')

    expect(result.user).to have_attributes(first_name: 'Айгуль', last_name: 'Серик', telegram_id: nil, phone: nil)
    expect(result.user.dentist_profile).to be_approved
    expect(result.membership).to be_active
    expect(DentistProfile.approved.in_city_slug('almaty')).to include(result.user.dentist_profile)
  end

  it "makes an owner the clinic's admin, without a dentist profile" do
    result = onboard(role: 'admin')

    expect(result.clinic_admin).to be_active
    expect(result.user.managed_clinics).to eq([clinic])
    expect(result.user.dentist_profile).to be_nil
  end

  it 'comes with a week-long invite for the person to open in Telegram' do
    invite = onboard(role: 'both').invite

    expect(invite).to be_invite.and be_pending
    expect(invite.user.dentist_profile).to be_present
    expect(invite.expires_at).to be_within(1.minute).of(7.days.from_now)
    expect(invite.deep_link('dentistry_bot')).to eq("https://t.me/dentistry_bot?start=invite_#{invite.token}")
  end

  it 'refuses an unknown role' do
    expect { onboard(role: 'owner') }.to raise_error(ArgumentError)
  end
end
