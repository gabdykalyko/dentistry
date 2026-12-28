# frozen_string_literal: true

require 'rails_helper'

# The clinic runs its own schedule: opening hours, each doctor's working hours,
# its pictures and where it is. Hours never drop a booking silently.
RSpec.describe 'Clinic hours and pictures in the cabinet', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { User.create!(first_name: 'Гульнара', telegram_id: 671_001, password: 'password123') }
  let(:doctor_user) { User.create!(first_name: 'Ерлан', last_name: 'Врачев', telegram_id: 671_002, password: 'password123') }
  let(:patient) { User.create!(first_name: 'Айгерим', telegram_id: 671_003, password: 'password123') }
  let!(:clinic) do
    Clinic.create!(name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000411',
                   email: 'hours@example.com', status: :approved).tap do |record|
      ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner)
    end
  end
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved) }
  let!(:membership) { ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active) }
  let(:hours_path) { "/account/clinics/#{clinic.id}/doctors/#{membership.id}/hours" }
  # A Monday at least a week ahead.
  let(:monday) { (Date.current + 7).next_occurring(:monday) }

  def week(*stretches, weekday: 1)
    { weekday.to_s => stretches.each_with_index.to_h { |(from, to), index| [index.to_s, { from:, to: }] } }
  end

  def book(time)
    Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: Time.zone.parse("#{monday} #{time}"))
  end

  before { login_as(owner) }

  it 'sets a doctor’s hours, with a break, and patients get the times' do
    patch hours_path, params: { week: week(%w[09:00 13:00], %w[14:00 18:00]) }

    expect(response).to redirect_to("/account/clinics/#{clinic.id}#team")
    expect(membership.work_schedules.in_order.map(&:to_range_s)).to eq(['09:00–13:00', '14:00–18:00'])
    expect(Appointments::Services::SlotFinder.new(membership.reload).slots_on(monday).size).to eq(16)

    login_as(doctor_user)
    get '/account/schedule'
    expect(response.body).to include('09:00–13:00')
  end

  it 'sets the clinic’s opening hours' do
    patch "/account/clinics/#{clinic.id}/hours", params: { week: week(['08:15', '20:00']) }

    expect(clinic.opening_hours.map(&:to_range_s)).to eq(['08:15–20:00'])
  end

  it 'refuses backwards, overlapping and off-the-half-hour times, and changes nothing' do
    [[%w[13:00 09:00]], [%w[09:00 13:00], %w[12:00 15:00]], [['09:15', '13:00']], [['09:00', '']]].each do |stretches|
      patch hours_path, params: { week: week(*stretches) }

      expect(response).to have_http_status(:unprocessable_content)
    end
    expect(membership.work_schedules).to be_empty
  end

  it 'lists the bookings new hours no longer cover and saves only on confirmation', :aggregate_failures do
    patch hours_path, params: { week: week(%w[09:00 18:00]) }
    inside = book('10:00')
    outside = book('17:00')

    patch hours_path, params: { week: week(%w[09:00 12:00]) }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('1 запись не попадает в новые часы', 'Айгерим', "/account/inbox/#{outside.id}")
    expect(response.body).not_to include("/account/inbox/#{inside.id}")
    expect(membership.work_schedules.map(&:to_range_s)).to eq(['09:00–18:00'])

    patch hours_path, params: { week: week(%w[09:00 12:00]), confirm: outside.id }

    expect(membership.work_schedules.reload.map(&:to_range_s)).to eq(['09:00–12:00'])
    expect(outside.reload).to be_pending
  end

  it 'asks again when the list has changed since it was shown' do
    first = book('17:00')
    book('17:30')

    patch hours_path, params: { week: week(%w[09:00 12:00]), confirm: first.id }

    expect(response).to have_http_status(:unprocessable_content)
    expect(membership.work_schedules).to be_empty
  end

  it 'copies Monday to the weekdays without saving' do
    patch hours_path, params: { week: week(%w[09:00 18:00]), copy_monday: '1' }

    expect(response.body).to include('name="week[5][0][from]" value="09:00"')
    expect(membership.work_schedules).to be_empty
  end

  it 'is for the clinic’s owner and admins only: not its doctor, not a stranger' do
    [doctor_user, patient].each do |user|
      login_as(user)
      get hours_path
      expect(response).to redirect_to('/account/clinics')
      patch hours_path, params: { week: week(%w[09:00 18:00]) }
      patch "/account/clinics/#{clinic.id}/hours", params: { week: week(%w[09:00 18:00]) }
      post "/account/clinics/#{clinic.id}/images", params: { logo: photo_upload }
    end

    expect(WorkSchedule.count + OpeningHour.count).to eq(0)
    expect(clinic.logo).not_to be_attached
  end

  it 'saves the district and the coordinates' do
    patch "/account/clinics/#{clinic.id}", params: { clinic: { name: 'Smile', city: 'Алматы', address: 'Абая 10',
                                                               phone: clinic.phone, email: clinic.email,
                                                               district: 'Медеуский', coordinates: '43.238949, 76.945465' } }

    expect(clinic.reload).to have_attributes(district: 'Медеуский', district_slug: be_present)
    expect(clinic).to be_located
  end

  it 'stores a logo and photos, refuses what is not a photo and a fourth picture', :aggregate_failures do
    post "/account/clinics/#{clinic.id}/images", params: { logo: photo_upload }
    expect(clinic.reload.logo).to be_attached
    expect(clinic.logo.filename.to_s).to start_with('clinic-')

    fake = Rack::Test::UploadedFile.new(StringIO.new('<html>'), 'image/jpeg', original_filename: 'x.jpg')
    post "/account/clinics/#{clinic.id}/images", params: { photos: [photo_upload, fake] }
    expect(clinic.photos.count).to eq(0)

    post "/account/clinics/#{clinic.id}/images", params: { photos: [photo_upload, photo_upload] }
    post "/account/clinics/#{clinic.id}/images", params: { photos: [photo_upload, photo_upload] }
    expect(clinic.photos.count).to eq(2)

    delete "/account/clinics/#{clinic.id}/images/#{clinic.photos.attachments.first.id}"
    expect(clinic.reload.photos.count).to eq(1)

    get "/account/clinics/#{clinic.id}"
    expect(response.body).to include('Удалить логотип')
  end
end
