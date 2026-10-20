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

  it 'adds a dentist to the clinic by phone' do
    run({ person_phone: '+77030001303', person_first_name: 'Айгуль', person_last_name: 'Серик', role: 'dentist' })

    user = User.find_by!(phone: '+77030001303')
    expect(user.dentist_profile.clinic_memberships.active.map(&:clinic)).to eq([clinic])
  end

  it 'says what went wrong instead of failing on a bad phone' do
    action = run({ person_phone: '123', person_first_name: 'Айгуль', role: 'dentist' })

    expect(action.response[:messages].pluck(:type)).to include(:error)
    expect(User.where(first_name: 'Айгуль')).to be_empty
  end
end
