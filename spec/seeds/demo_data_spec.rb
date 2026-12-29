# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/seeds/demo_data').to_s

RSpec.describe DemoData, :aggregate_failures do
  def allow_demo(value: true)
    allow(Rails.configuration.x).to receive(:demo_data).and_return(value)
  end

  def counts
    [User, Clinic, DentistProfile, ClinicMembership, WorkSchedule, OpeningHour, ClinicService, ClinicBranch,
     ClinicAdmin, Appointment, BusyTime, VisitLength, Review, DentistCase, CasePhoto, ActiveStorage::Attachment].map(&:count)
  end

  describe 'the guard' do
    it 'refuses to fill or remove without DEMO_DATA=on, touching nothing' do
      allow_demo(value: false)

      expect { described_class.fill! }.to raise_error(DemoData::Refused)
      expect { described_class.remove! }.to raise_error(DemoData::Refused)
      expect(counts).to all(eq(0))
    end

    it 'refuses on a deployment open to search engines even with DEMO_DATA=on' do
      allow_demo
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with('SEO_INDEXING').and_return('on')

      expect { described_class.fill! }.to raise_error(DemoData::Refused)
      expect(Clinic.count).to eq(0)
    end
  end

  describe 'filling' do
    before do
      allow_demo
      travel_to Time.zone.local(2026, 12, 28, 12, 0)
      described_class.fill!
    end

    it 'makes the clinics, dentists, portfolio and bookings in every status' do
      expect(Clinic.approved.count).to eq(12)
      expect(DentistProfile.approved.count).to eq(40)
      expect(Clinic.distinct.count(:district)).to eq(8)
      expect(Appointment.group(:status).count.keys).to match_array(Appointment.statuses.keys)
      expect(DentistCase.pluck(:status)).to eq(%w[approved approved])
      expect(Review.all.map(&:appointment)).to all(be_completed)
      expect(Review.count).to eq(45)
    end

    it 'leaves every dentist free times in the coming days' do
      free = ClinicMembership.active.includes(:work_schedules).group_by(&:dentist_profile_id).values.map do |places|
        places.any? { |m| Appointments::Services::SlotFinder.new(m).dates_with_slots(limit: 1).any? }
      end

      expect(free).to all(be(true))
    end

    it 'keeps upcoming requests inside the schedules and ahead of now' do
      Appointment.where(status: %i[pending confirmed]).find_each do |appointment|
        # The calendar's days have visits under way; the scattered ones are ahead.
        expect(appointment.entered_by_id ? appointment.ends_at : appointment.requested_at).to be > Time.current
        expect(appointment).to be_valid
      end
    end

    # What the calendar is shown with: a whole day, not one block of a kind.
    it 'fills a working day: lengths, a break, a no-show and a request waiting' do
      clinic = Clinic.find(described_class.id(:clinic, 1))
      # Noon on a Monday: half the day behind, half ahead.
      today = clinic.appointments.where(requested_at: Date.current.all_day)

      expect(today.distinct.pluck(:status)).to include('completed', 'confirmed', 'no_show', 'pending')
      expect(today.distinct.pluck(:duration_minutes)).to include(30, 60, 120)
      expect(today.group(:dentist_profile_id).count.values).to all(be >= 4)
      expect(clinic.busy_times.where(starts_at: Date.current.all_day).distinct.pluck(:kind)).to contain_exactly('break', 'busy')
      expect(today.where.not(guest_phone: nil).pluck(:guest_phone)).to all(start_with('+7000'))
    end

    it 'can reach nobody: no Telegram, no real phone, no notification' do
      expect(User.where.not(telegram_id: nil).or(User.where.not(phone: nil))).to be_empty
      expect(PushDevice.count).to eq(0)
      expect(Clinic.pluck(:phone)).to all(start_with('+7000'))
      expect(Clinic.pluck(:whatsapp).compact).to all(start_with('+7000'))
      expect(Clinic.pluck(:email)).to all(end_with('@demo.invalid'))
      expect(enqueued_jobs.pluck(:job).map(&:name)).not_to include(
        'AppointmentNotificationJob', 'TelegramMessageJob', 'PushNotificationJob',
        'ModerationNoticeJob', 'ClinicInvitationNoticeJob'
      )
      expect { AppointmentReminderJob.perform_now }.not_to have_enqueued_job(TelegramMessageJob)
    end

    it 'makes no duplicates on a second run' do
      expect { described_class.fill! }.not_to(change { counts })
    end

    it 'moves passed requests ahead again on a later run, and starts the working days over' do
      scattered = -> { Appointment.where(id: described_class.ids(:appointment)).count }
      travel 20.days

      expect { described_class.fill! }.not_to(change(&scattered))
      expect(Appointment.where(status: %i[pending confirmed]).map(&:ends_at)).to all(be > Time.current)
      days = Appointment.where(entered_by_id: described_class.ids(:owner)).pluck(:requested_at).map(&:to_date)
      expect(days.min).to be_between(Date.current - 7, Date.current - 1)
      expect(days.max).to be > Date.current + 10
    end
  end

  describe 'pictures' do
    before do
      allow_demo
      described_class.fill!
    end

    def blob_names
      ActiveStorage::Attachment.where(record_type: %w[DentistProfile Clinic])
                               .map { |attachment| attachment.blob.filename.to_s }.sort
    end

    it 'gives every dentist a portrait and every clinic a logo and two rooms' do
      expect(DentistProfile.all.map { |d| d.photo.attached? }).to all(be(true))
      expect(Clinic.all.map { |c| [c.logo.attached?, c.photos.count] }).to all(eq([true, 2]))
      expect(blob_names).to all(start_with('demo-'))
    end

    it 'brings an earlier fill up to date without duplicates or messages' do
      names = blob_names
      stale = [DentistProfile.first.photo.blob, Clinic.first.logo.blob, Clinic.first.photos.first.blob]
      stale.each { |blob| blob.update!(filename: 'demo-old.jpg') }
      clear_enqueued_jobs

      expect { described_class.fill! }.not_to(change { counts })
      perform_enqueued_jobs(only: ActiveStorage::PurgeJob)
      expect(blob_names).to eq(names)
      expect(enqueued_jobs.pluck(:job).map(&:name).uniq - %w[ActiveStorage::AnalyzeJob]).to eq([])
    end

    it 'fills in the portraits and pictures an older fill did not have' do
      ActiveStorage::Attachment.where(record_type: %w[DentistProfile Clinic]).find_each(&:purge)

      described_class.fill!

      expect(DentistProfile.all.map { |d| d.photo.attached? }).to all(be(true))
      expect(Clinic.all.map { |c| c.photos.count }).to all(eq(2))
    end

    it 'leaves a picture somebody uploaded by hand' do
      clinic = Clinic.first
      clinic.logo.blob.update!(filename: 'clinic-own.png')

      described_class.fill!

      expect(clinic.reload.logo.filename.to_s).to eq('clinic-own.png')
    end

    it 'takes the pictures away with the demo data' do
      described_class.remove!
      perform_enqueued_jobs(only: ActiveStorage::PurgeJob)

      expect(ActiveStorage::Attachment.where(record_type: %w[DentistProfile Clinic]).count).to eq(0)
    end

    it 'keeps no metadata in what is committed' do
      files = Dir.glob(File.join(DemoData::Images::DIR, '**/*.{jpg,png}'))

      expect(files).not_to be_empty
      expect(files.sum { |file| File.size(file) }).to be < 6.megabytes
      expect(files.map { |file| Vips::Image.new_from_file(file).get_fields.grep(/exif|xmp|iptc|comment/) }).to all(eq([]))
    end
  end

  describe 'the article pairs' do
    before do
      allow_demo
      described_class.fill!
    end

    it 'gives one pair each to two dentists who do that procedure, with who made it' do
      cases = DentistCase.all.to_a

      expect(cases.map(&:dentist_profile_id).uniq.size).to eq(2)
      cases.each do |dentist_case|
        expect(dentist_case.dentist_profile.dentist_services.pluck(:service_id)).to include(dentist_case.service_id)
        expect(dentist_case.credit.url).to start_with('https://pmc.ncbi.nlm.nih.gov/articles/PMC')
        expect(dentist_case.photos.map(&:stage)).to contain_exactly('before', 'after')
      end
    end

    it 'takes the place of an older fill’s cases without messaging moderators' do
      DentistCase.find(described_class.id(:case, 1)).update!(title: 'Старый рисунок', source_credit: nil)
      extra = DentistCase.create!(id: described_class.id(:case, 16), title: 'Старая работа', status: :approved,
                                  dentist_profile_id: described_class.id(:dentist, 2))
      clear_enqueued_jobs

      described_class.fill!

      expect(DentistCase.where(id: extra.id)).not_to exist
      expect(DentistCase.all.map(&:credit)).to all(be_present)
      expect(CasePhoto.count).to eq(4)
      expect(enqueued_jobs.pluck(:job).map(&:name)).not_to include('ModerationNoticeJob')
    end

    it 'takes the pairs and their files away with the demo data' do
      described_class.remove!
      perform_enqueued_jobs(only: ActiveStorage::PurgeJob)

      expect([DentistCase.count, CasePhoto.count]).to eq([0, 0])
      expect(ActiveStorage::Attachment.where(record_type: 'CasePhoto')).to be_empty
    end
  end

  it 'stores every file even where jobs run at once' do
    allow_demo

    perform_enqueued_jobs { described_class.fill! }

    lost = ActiveStorage::Blob.all.reject { |blob| blob.service.exist?(blob.key) }
    expect(lost).to be_empty
  end

  describe 'removing' do
    let(:patient) { User.create!(first_name: 'Настоящий', telegram_id: 1001, password: 'password123') }
    let(:clinic) do
      Clinic.create!(name: 'Настоящая', city: 'Алматы', address: 'ул. 1', phone: '+77270000000', email: 'a@b.kz',
                     status: :approved)
    end
    let(:dentist) do
      user = User.create!(first_name: 'Врач', telegram_id: 1002, password: 'password123')
      DentistProfile.create!(user:, status: :approved)
    end
    let!(:membership) do
      ClinicMembership.create!(clinic:, dentist_profile: dentist, status: :active, consultation_price: 7_000)
    end

    before { allow_demo }

    # A real patient books a demo dentist, a real dentist joins a demo clinic,
    # and a journal fact names a demo dentist as its checker.
    def use_demo_records(demo)
      finder = Appointments::Services::SlotFinder.new(demo)
      Appointment.create!(patient:, clinic_id: demo.clinic_id, dentist_profile_id: demo.dentist_profile_id,
                          requested_at: finder.slots_on(finder.dates_with_slots(limit: 1).first).last)
      ClinicMembership.create!(clinic_id: demo.clinic_id, dentist_profile: dentist, status: :active,
                               consultation_price: 1_000)
      Post.create!(kind: :fact, title: 'Факт', status: :published, reviewed_by_dentist_id: demo.dentist_profile_id)
    end

    def invite(user, clinic)
      invitation = Clinics::Services::AdminRights.new(clinic.owners.first).invite(clinic:).invitation
      Clinics::Services::AdminRights.new(user).accept(invitation.token).admin
    end

    # The owner looks at the calendar as an administrator of a demo clinic.
    it 'keeps a real administrator’s seat through a fill, and takes out only the seat' do
      described_class.fill!
      demo = Clinic.find(described_class.id(:clinic, 1))
      seat = invite(patient, demo)
      account = patient.reload.attributes

      described_class.fill!
      expect([seat.reload.status, patient.reload.managed_clinics]).to eq(['active', [demo]])
      expect(patient.attributes).to eq(account)

      described_class.remove!
      expect(patient.reload.attributes).to eq(account)
      expect([ClinicAdmin.count, ClinicAdminInvitation.count]).to eq([0, 0])
    end

    it 'takes out the demo data only and leaves real accounts, clinics and visits' do
      real = Appointment.create!(patient:, clinic:, dentist_profile: dentist, requested_at: 2.days.from_now.change(hour: 10))
      described_class.fill!

      described_class.remove!

      expect(User.all).to contain_exactly(patient, dentist.user)
      expect(Clinic.all).to contain_exactly(clinic)
      expect(DentistProfile.all).to contain_exactly(dentist)
      expect(ClinicMembership.all).to contain_exactly(membership)
      expect(Appointment.all).to contain_exactly(real)
      gone = [Review, DentistCase, CasePhoto, BusyTime, VisitLength, WorkSchedule, OpeningHour, ClinicAdmin]
      expect(gone.map(&:count)).to all(eq(0))
    end

    it 'takes what real people did with demo records, and says how many requests' do
      described_class.fill!
      demo = ClinicMembership.find_by!(dentist_profile_id: described_class.id(:dentist, 1))
      post = use_demo_records(demo)

      expect(described_class.remove!).to include(real_requests: 1)
      expect(dentist.reload.consultation_price_from).to eq(7_000)
      expect(User.where(id: patient.id)).to exist
      expect(post.reload).to be_draft
    end

    it 'can fill again after removing' do
      described_class.fill!
      described_class.remove!

      expect { described_class.fill! }.to change(Clinic, :count).by(12)
    end
  end
end
