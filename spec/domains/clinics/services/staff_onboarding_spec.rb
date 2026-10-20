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

  def onboard(role:, phone: '+7 703 000 12 03', first_name: 'Айгуль', last_name: 'Серик')
    described_class.new(clinic:, phone:, first_name:, last_name:, role:, by: staff).call
  end

  it 'puts a dentist on the site: an approved profile and a membership confirmed on both sides' do
    result = onboard(role: 'dentist')

    expect(result.user).to have_attributes(phone: '+77030001203', first_name: 'Айгуль', last_name: 'Серик')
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

  it 'adds a role to someone already there, and changes nothing when run again' do
    onboard(role: 'admin')
    onboard(role: 'both')
    onboard(role: 'both')

    user = User.find_by!(phone: '+77030001203')
    expect([ClinicAdmin.where(user:).count, ClinicMembership.where(dentist_profile: user.dentist_profile).count]).to eq([1, 1])
  end

  it 'refuses a phone that is not one' do
    expect { onboard(role: 'dentist', phone: '123') }.to raise_error(ActiveRecord::RecordInvalid)
  end
end
