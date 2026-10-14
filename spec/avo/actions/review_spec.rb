# frozen_string_literal: true

require 'rails_helper'

# Moderation used to be a React page with its own resolvers and mutations; it is
# now Avo actions, one per outcome (Одобрить, Отклонить, and for reviews Скрыть
# and Вернуть), all sharing Avo::Actions::Review.
RSpec.describe Avo::Actions::Review do
  let(:moderator) do
    User.create!(
      phone: '+77015550700', email: 'moderator@example.com', first_name: 'Мод', role: :moderator,
      password: 'password123', password_confirmation: 'password123'
    )
  end

  def create_pending_dentist
    user = User.create!(
      phone: '+77015550701', email: 'pending-dentist@example.com', first_name: 'Врач',
      password: 'password123', password_confirmation: 'password123'
    )
    DentistProfile.create!(user:, status: :pending, years_of_experience: 3, submitted_at: 1.day.ago)
  end

  def create_pending_clinic
    Clinic.create!(
      name: 'Новая клиника', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
      phone: '+77015550702', email: 'pending-clinic@example.com', status: :pending, submitted_at: 1.day.ago
    )
  end

  def run(records, decision)
    action = { 'approved' => Avo::Actions::Approve, 'rejected' => Avo::Actions::Reject }.fetch(decision)
    action.new.handle(query: records, fields: {}, current_user: moderator, resource: nil)
  end

  it 'approves a dentist profile and records who decided' do
    profile = create_pending_dentist

    run(DentistProfile.where(id: profile.id), 'approved')

    expect(profile.reload).to be_approved
    expect(profile.reviewed_by).to eq(moderator)
    expect(profile.reviewed_at).to be_present
  end

  it 'rejects a dentist profile' do
    profile = create_pending_dentist

    run(DentistProfile.where(id: profile.id), 'rejected')

    expect(profile.reload).to be_rejected
  end

  it 'works on clinics too' do
    clinic = create_pending_clinic

    run(Clinic.where(id: clinic.id), 'approved')

    expect(clinic.reload).to be_approved
    expect(clinic.reviewed_by).to eq(moderator)
  end

  it 'handles several records at once' do
    first = create_pending_dentist
    second_user = User.create!(
      phone: '+77015550703', email: 'pending-dentist-2@example.com', first_name: 'Врач2',
      password: 'password123', password_confirmation: 'password123'
    )
    second = DentistProfile.create!(user: second_user, status: :pending, years_of_experience: 1)

    run(DentistProfile.where(id: [first.id, second.id]), 'approved')

    expect([first.reload, second.reload]).to all(be_approved)
  end

  it 'hides a review and puts it back' do
    review = instance_double(Review)
    allow(review).to receive(:update!)

    Avo::Actions::HideReview.new.handle(query: [review], fields: {}, current_user: moderator, resource: nil)
    expect(review).to have_received(:update!).with(hash_including(status: :rejected, reviewed_by: moderator))

    Avo::Actions::RestoreReview.new.handle(query: [review], fields: {}, current_user: moderator, resource: nil)
    expect(review).to have_received(:update!).with(hash_including(status: :approved, reviewed_by: moderator))
  end
end
