# frozen_string_literal: true

require 'rails_helper'

# A new request reaches the dentist and the clinic's admins on their phones,
# with the time and the clinic and nothing about the patient.
RSpec.describe PushNotificationJob do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000810', email: 'push@example.com', status: :approved)
  end
  let!(:dentist_user) { person('+77030000811', 'Врач') }
  let!(:admin_user) { person('+77030000812', 'Админ') }
  let!(:bystander) { person('+77030000813', 'Другой') }
  let!(:appointment) do
    dentist = DentistProfile.create!(user: dentist_user, status: :approved)
    ClinicAdmin.create!(clinic:, user: admin_user, status: :active)
    Appointment.new(dentist_profile: dentist, clinic:, requested_at: 2.days.from_now.change(hour: 11),
                    status: :pending, guest_name: 'Айгерим Секретова', guest_phone: '+77015550199',
                    comment: 'Болит зуб').tap { |record| record.save!(validate: false) }
  end

  def person(phone, name) = User.create!(phone:, first_name: name, password: 'password123', password_confirmation: 'password123')

  before do
    [dentist_user, admin_user, bystander].each_with_index do |user, index|
      PushDevice.create!(user:, token: "ExponentPushToken[#{index}]", platform: :ios, last_seen_at: Time.current)
    end
  end

  # What Expo was asked to deliver, with every message accepted.
  def capture_pushes
    sent = []
    http = lambda do |_url, _headers, payload|
      sent.concat(payload)
      { 'data' => payload.map { { 'status' => 'ok' } } }
    end
    allow(Auth::Services::PushSender).to receive(:new).and_return(Auth::Services::PushSender.new(http:, access_token: nil))
    sent
  end

  it 'reaches the dentist and the clinic admins, saying nothing about the patient' do
    sent = capture_pushes

    described_class.perform_now(appointment_id: appointment.id)

    expect(sent.pluck(:to)).to contain_exactly('ExponentPushToken[0]', 'ExponentPushToken[1]')
    expect(sent.first[:body]).to include('Smile City')
    expect(sent.to_json).not_to include('Айгерим', 'Болит', '+77015550199')
    expect(sent.first[:data]).to eq(appointmentId: appointment.id, url: "/request/#{appointment.id}")
  end

  it 'is queued with the SMS when a request arrives' do
    expect { Appointments::Services::Notifier.new(appointment).notify_clinic }
      .to have_enqueued_job(described_class).with(appointment_id: appointment.id)
  end
end
