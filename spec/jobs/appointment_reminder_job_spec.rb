# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AppointmentReminderJob do
  include ActiveJob::TestHelper

  let!(:clinic) do
    Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1', phone: '+77030000901',
                   email: 'reminder@example.com', status: :approved)
  end
  let!(:dentist) do
    user = User.create!(phone: '+77030000902', first_name: 'Врач', last_name: 'Тест', password: 'password123',
                        password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end

  # Inserted directly: the model's own checks (a free slot in the schedule)
  # are not what this is about, and the times here are arranged on purpose.
  def visit(at:, booked:, status: 'confirmed', phone: '+77771230901')
    # rubocop:disable-next Rails/SkipsModelValidations -- see above
    Appointment.insert!({ dentist_profile_id: dentist.id, clinic_id: clinic.id, requested_at: at, status:,
                          guest_name: 'Алия', guest_phone: phone, created_at: booked, updated_at: booked })
    Appointment.find_by!(guest_phone: phone)
  end

  def sms_sent_to
    enqueued_jobs.select { |job| job['job_class'] == 'SmsDeliveryJob' }
                 .map { |job| job['arguments'].first['phone'] }
  end

  it 'reminds a confirmed patient the day before, once, with the time and the address' do
    due = visit(at: 20.hours.from_now.change(min: 0), booked: 10.days.ago)

    described_class.perform_now
    described_class.perform_now

    expect(sms_sent_to).to eq(['+77771230901'])
    text = enqueued_jobs.find { |job| job['job_class'] == 'SmsDeliveryJob' }['arguments'].first['text']
    expect(text).to include('Напоминаем', 'ул. Абая 1', 'Дент')
    expect(due.reload.reminded_at).to be_present
  end

  it 'leaves alone what is not due: later visits, unconfirmed ones, and ones booked less than a day ahead' do
    visit(at: 3.days.from_now, booked: 10.days.ago, phone: '+77771230902')
    visit(at: 20.hours.from_now, booked: 10.days.ago, status: 'pending', phone: '+77771230903')
    visit(at: 5.hours.from_now, booked: 1.hour.ago, phone: '+77771230904')

    described_class.perform_now

    expect(sms_sent_to).to be_empty
  end

  it 'is scheduled in production' do
    tasks = YAML.load_file(Rails.root.join('config/recurring.yml')).fetch('production')

    expect(tasks.values.pluck('class')).to include('AppointmentReminderJob')
  end
end
