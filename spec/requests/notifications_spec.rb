# frozen_string_literal: true

require 'rails_helper'

# The marketplace loop only closes if the other side hears about it. A request
# that reaches the database and nobody's phone has connected nobody.
RSpec.describe 'Appointment notifications', type: :request do
  let(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000101', email: 'smile@example.com', status: :approved
    )
  end

  let(:dentist) do
    user = User.create!(
      phone: '+77030000102', email: 'dentist@example.com', first_name: 'Асель', last_name: 'Серик',
      password: 'password123', password_confirmation: 'password123'
    )
    DentistProfile.create!(user:, status: :approved)
  end

  let!(:membership) do
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
  end

  def book(status: :pending)
    Appointment.create!(
      dentist_profile: dentist, clinic:, requested_at: 2.days.from_now.change(min: 0, sec: 0, usec: 0),
      status:, guest_name: 'Мадина', guest_phone: '+77015550077'
    )
  end

  it 'tells the clinic about a new request without waiting to be asked' do
    expect { book }
      .to have_enqueued_job(AppointmentNotificationJob).with(appointment_id: anything, audience: 'clinic')
  end

  it 'sends the clinic something it can act on' do
    appointment = book
    allow(Auth::Services::SmsDeliverer).to receive(:deliver)

    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'clinic')
    end

    expect(Auth::Services::SmsDeliverer).to have_received(:deliver) do |phone:, text:|
      expect(phone).to eq('+77030000101')
      expect(text).to include('Мадина', '+77015550077', 'Асель Серик')
    end
  end

  it 'tells the patient when the clinic answers' do
    appointment = book

    expect { appointment.update!(status: :confirmed) }
      .to have_enqueued_job(AppointmentNotificationJob).with(appointment_id: appointment.id, audience: 'patient')
  end

  it 'says nothing to the patient about bookkeeping the clinic does afterwards' do
    appointment = book
    appointment.update!(status: :confirmed)
    allow(Auth::Services::SmsDeliverer).to receive(:deliver)

    appointment.update!(status: :completed)
    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'patient')
    end

    expect(Auth::Services::SmsDeliverer).not_to have_received(:deliver)
  end

  it 'stays quiet when the appointment is gone by the time the job runs' do
    appointment = book
    id = appointment.id
    appointment.destroy!
    allow(Auth::Services::SmsDeliverer).to receive(:deliver)

    perform_enqueued_jobs { AppointmentNotificationJob.perform_later(appointment_id: id, audience: 'clinic') }

    expect(Auth::Services::SmsDeliverer).not_to have_received(:deliver)
  end

  it 'reaches a patient who has an account rather than guest fields' do
    patient = User.find_or_create_patient_by_phone!(phone: '+77015550078', name: 'Айгуль')
    appointment = Appointment.create!(
      dentist_profile: dentist, clinic:, requested_at: 3.days.from_now.change(min: 0, sec: 0, usec: 0),
      status: :pending, patient:
    )
    appointment.update!(status: :confirmed)
    allow(Auth::Services::SmsDeliverer).to receive(:deliver)

    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'patient')
    end

    expect(Auth::Services::SmsDeliverer).to have_received(:deliver).with(phone: '+77015550078', text: anything)
  end
end
