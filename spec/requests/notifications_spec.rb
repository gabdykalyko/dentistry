# frozen_string_literal: true

require 'rails_helper'

# The marketplace loop only closes if the other side hears about it. A request
# that reaches the database and nobody's Telegram has connected nobody.
# rubocop:disable-next RSpec/MultipleMemoizedHelpers -- the cast of a booking: clinic, dentist, admin, patient
RSpec.describe 'Appointment notifications', type: :request do
  let(:sent) { [] }

  let(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000101', email: 'smile@example.com', status: :approved
    )
  end

  let(:dentist) do
    user = User.create!(email: 'dentist@example.com', first_name: 'Асель', last_name: 'Серик', telegram_id: 800_001,
                        password: 'password123')
    DentistProfile.create!(user:, status: :approved)
  end

  let(:clinic_admin) do
    User.create!(first_name: 'Регистратор', telegram_id: 800_002, password: 'password123').tap do |admin|
      ClinicAdmin.create!(clinic:, user: admin, status: :active)
    end
  end

  let(:patient) do
    User.create!(first_name: 'Мадина', telegram_id: 800_003, telegram_username: 'madina', password: 'password123')
  end

  let!(:membership) do
    ClinicMembership.create!(
      clinic:, dentist_profile: dentist, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
  end

  before do
    allow(Auth::Services::TelegramBot).to receive(:configured?).and_return(true)
    allow(Auth::Services::TelegramBot).to receive(:send_message) { |chat_id:, text:, **| sent << [chat_id, text] }
  end

  def book(status: :pending)
    Appointment.create!(
      dentist_profile: dentist, clinic:, requested_at: 2.days.from_now.change(min: 0, sec: 0, usec: 0),
      status:, patient:
    )
  end

  it 'tells the clinic about a new request without waiting to be asked' do
    expect { book }
      .to have_enqueued_job(AppointmentNotificationJob).with(appointment_id: anything, audience: 'clinic')
  end

  it 'sends the dentist and the clinic admins something they can act on, with a way to write to the patient' do
    clinic_admin
    appointment = book

    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'clinic')
    end

    expect(sent.map(&:first)).to contain_exactly(800_001, 800_002)
    expect(sent.first.last).to include('<a href="https://t.me/madina">Мадина</a>', 'Асель Серик')
  end

  it 'tells the patient when the clinic answers' do
    appointment = book

    expect { appointment.update!(status: :confirmed) }
      .to have_enqueued_job(AppointmentNotificationJob).with(appointment_id: appointment.id, audience: 'patient')

    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'patient')
    end
    expect(sent).to contain_exactly([800_003, a_string_including('Приём подтверждён', 'Smile City')])
  end

  it 'says nothing to the patient about bookkeeping the clinic does afterwards' do
    appointment = book
    appointment.update!(status: :confirmed)
    appointment.update!(status: :completed)

    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'patient')
    end

    expect(sent).to be_empty
  end

  it 'stays quiet when the appointment is gone by the time the job runs' do
    appointment = book
    id = appointment.id
    appointment.destroy!

    perform_enqueued_jobs { AppointmentNotificationJob.perform_later(appointment_id: id, audience: 'clinic') }

    expect(sent).to be_empty
  end

  it 'skips people who have no Telegram on their account' do
    dentist.user.update!(telegram_id: nil)
    appointment = book

    perform_enqueued_jobs do
      AppointmentNotificationJob.perform_later(appointment_id: appointment.id, audience: 'clinic')
    end

    expect(sent).to be_empty
  end
end
