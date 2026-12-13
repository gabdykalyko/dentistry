# frozen_string_literal: true

require 'rails_helper'

# A review from the app, earned the same way as on the site.
RSpec.describe 'createReview', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030001101', email: 'review-app@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030001102', first_name: 'Врач', password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end
  let!(:patient) { User.create!(phone: '+77030001103', first_name: 'Алия', password: 'password123', password_confirmation: 'password123') }
  let(:token) { login_as(patient).dig('data', 'pollTelegramLogin', 'token').tap { reset! } }

  def visit(status:)
    Appointment.new(patient:, dentist_profile: dentist, clinic:, requested_at: 3.days.ago, status:)
               .tap { |record| record.save!(validate: false) }
  end

  def review(appointment, **input)
    variables = { input: { appointmentId: appointment.id, target: 'dentist', rating: 5, **input } }
    graphql_request(query: <<~GRAPHQL, token:, variables:)
      mutation($input: CreateReviewInput!) { createReview(input: $input) { success errors { code } } }
    GRAPHQL
      .dig('data', 'createReview')
  end

  it 'publishes a review of a completed visit, with its tags, once' do
    appointment = visit(status: :completed)

    expect(review(appointment, tags: %w[painless explained], body: 'Спасибо')['success']).to be(true)
    expect(dentist.reviews.sole).to have_attributes(rating: 5, tags: %w[painless explained])
    expect(review(appointment)['errors']).to eq([{ 'code' => 'ALREADY_REVIEWED' }])
  end

  it 'refuses a visit that has not happened, or a tag that is not on the list' do
    expect(review(visit(status: :confirmed))['errors']).to eq([{ 'code' => 'APPOINTMENT_NOT_FOUND' }])
    expect(review(visit(status: :completed), tags: %w[cheap])['success']).to be(false)
  end
end
