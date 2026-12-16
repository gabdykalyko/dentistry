# frozen_string_literal: true

require 'rails_helper'

# "Удалить аккаунт", as the stores require. A patient goes at once, leaving the
# clinic its records without the person; a professional's request goes to staff.
RSpec.describe 'deleteAccount', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030001401', email: 'delete@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030001402', first_name: 'Врач', password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end
  let!(:patient) do
    User.create!(phone: '+77030001403', first_name: 'Алия', password: 'password123', password_confirmation: 'password123')
  end

  def visit(status:, at:)
    Appointment.new(patient:, dentist_profile: dentist, clinic:, requested_at: at, status:,
                    comment: 'Болит зуб, Алия, +77010000000')
               .tap { |record| record.save!(validate: false) }
  end

  def delete_account(user)
    token = login_as(user).dig('data', 'pollTelegramLogin', 'token').tap { reset! }
    result = graphql_request(query: 'mutation { deleteAccount(input: {}) { outcome } }', token:)
    [result.dig('data', 'deleteAccount', 'outcome'), token]
  end

  it 'deletes a patient, cancelling what is ahead and keeping the clinic\'s past records without them' do
    upcoming = visit(status: :confirmed, at: 2.days.from_now)
    past = visit(status: :completed, at: 3.days.ago)

    outcome, = delete_account(patient)

    expect(outcome).to eq('deleted')
    expect(User.exists?(patient.id)).to be(false)
    expect(upcoming.reload).to have_attributes(status: 'cancelled', patient_id: nil, guest_phone: nil)
    expect(past.reload).to have_attributes(guest_name: Auth::Services::AccountDeletion::ANONYMOUS, comment: nil)
    expect(upcoming.comment).to be_nil
  end

  it 'takes the patient\'s reviews with them, and their token stops working' do
    Review.create!(appointment: visit(status: :completed, at: 3.days.ago), author: patient, reviewable: dentist, rating: 1)

    _, token = delete_account(patient)

    expect(dentist.reload.reviews_count).to eq(0)
    expect(graphql_request(query: '{ currentUser { id } }', token:).dig('data', 'currentUser')).to be_nil
  end

  it 'records a professional\'s request for staff instead of deleting' do
    outcome, = delete_account(dentist.user)

    expect(outcome).to eq('requested')
    expect(dentist.user.reload.deletion_requested_at).to be_present
  end

  it 'deletes a former clinic admin who invited people, keeping the seats they gave' do
    invitee = User.create!(phone: '+77030001404', first_name: 'Админ', password: 'x' * 32)
    ClinicAdmin.create!(clinic:, user: patient, role: :admin, status: :removed, removed_at: 1.day.ago)
    kept = ClinicAdmin.create!(clinic:, user: invitee, invited_by: patient, role: :admin, status: :active)

    outcome, = delete_account(patient)

    expect(outcome).to eq('deleted')
    expect(kept.reload).to have_attributes(status: 'active', invited_by_id: nil)
  end

  it 'records a staff member\'s request instead of deleting' do
    moderator = User.create!(phone: '+77030001405', first_name: 'Модератор', role: :moderator, password: 'x' * 32)

    outcome, = delete_account(moderator)

    expect(outcome).to eq('requested')
    expect(User.exists?(moderator.id)).to be(true)
  end
end
