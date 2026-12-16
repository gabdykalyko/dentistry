# frozen_string_literal: true

require 'rails_helper'

# "Добавить сотрудника" on a clinic in the panel: the action reads its own
# field names (not the clinic's, which Avo would prefill) and reports back.
RSpec.describe Avo::Actions::AddClinicStaff do
  let(:staff) do
    User.create!(phone: '+77030001301', first_name: 'Мод', role: :admin, password: 'password123',
                 password_confirmation: 'password123')
  end
  let!(:clinic) do
    Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030001302',
                   email: 'staff-action@example.com', status: :approved)
  end

  def run(fields, query: Clinic.where(id: clinic.id))
    action = described_class.new
    action.handle(query:, fields:, current_user: staff, resource: nil)
    action
  end

  it 'adds a dentist to the clinic and answers with the invite link' do
    allow(Auth::Services::TelegramBot).to receive(:username).and_return('dentistry_bot')
    action = run({ person_first_name: 'Айгуль', person_last_name: 'Серик', role: 'dentist' })

    user = User.find_by!(first_name: 'Айгуль')
    expect(user.dentist_profile.clinic_memberships.active.map(&:clinic)).to eq([clinic])
    invite = TelegramLogin.invite.find_by!(user:)
    expect(action.response[:messages].pick(:body)).to include("https://t.me/dentistry_bot?start=invite_#{invite.token}")
  end

  it 'says so when there is no bot to send an invite through, and makes nobody' do
    allow(Auth::Services::TelegramBot).to receive(:username).and_return(nil)
    staff
    action = nil

    expect { action = run({ person_first_name: 'Айгуль', role: 'dentist' }) }.not_to change(User, :count)
    expect(action.response[:messages].pluck(:type)).to include(:error)
    expect(TelegramLogin.invite).to be_empty
  end
end
