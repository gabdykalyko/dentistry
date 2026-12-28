# frozen_string_literal: true

require 'rails_helper'

# What a first clinic and its doctors run into between signing in and the first
# confirmed request (second QA run).
RSpec.describe 'Onboarding a clinic and its doctors', type: :request do # rubocop:disable RSpec/MultipleMemoizedHelpers
  let(:owner) { User.create!(first_name: 'Гульнара', telegram_id: 673_001, password: 'password123') }
  let(:doctor_user) do
    User.create!(first_name: 'Динара', last_name: 'Ахметова', telegram_id: 673_002, password: 'password123')
  end
  let(:patient) { User.create!(first_name: 'Айгерим', telegram_id: 673_003, password: 'password123') }
  let(:moderator) { User.create!(first_name: 'Модест', telegram_id: 673_004, password: 'password123', role: :admin) }
  let!(:clinic) { clinic_of('Smile') }
  let(:specialization) { Specialization.create!(name: 'Терапевт', slug: 'terapevt') }
  let!(:profile) { DentistProfile.create!(user: doctor_user, status: :approved, specializations: [specialization]) }

  def clinic_of(name, status: :approved)
    Clinic.create!(name:, city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000413',
                   email: "#{name.downcase}@example.com", status:).tap do |record|
      ClinicAdmin.create!(clinic: record, user: owner, status: :active, role: :owner)
    end
  end

  def join(clinic, status: :active)
    ClinicMembership.create!(clinic:, dentist_profile: profile, status:)
  end

  # What the bot would send this person for what happens in the block: the jobs
  # it sets off run, the messages themselves stay queued to be read.
  def messages_to(user, &)
    clear_enqueued_jobs
    perform_enqueued_jobs(except: TelegramMessageJob, &)
    enqueued_jobs.select { |job| job['job_class'] == 'TelegramMessageJob' }
                 .map { |job| job['arguments'].first }
                 .select { |args| args['chat_id'] == user.telegram_id }.pluck('text')
  end

  def week_day
    (Date.current + 7).next_occurring(:monday)
  end

  def book(clinic:, at: '10:00')
    Appointment.create!(patient:, dentist_profile: profile, clinic:, requested_at: Time.zone.parse("#{week_day} #{at}"))
  end

  describe 'a rejected clinic' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let!(:rejected) { clinic_of('Dent', status: :rejected) }

    it 'is not offered to patients anywhere', :aggregate_failures do
      join(rejected)

      get '/dentists/almaty'
      expect(response.body).not_to include('Ахметова')

      join(clinic)
      get '/dentists/almaty'
      expect(response.body).to include('Ахметова')
      expect(response.body).not_to include('Dent')
      get "/dentist/#{profile.id}"
      expect(response.body).not_to include(rejected.id)

      body = graphql_request(query: "{ dentistDetail(id: \"#{profile.id}\") { clinics { id } } }")
      expect(body.dig('data', 'dentistDetail', 'clinics')).to eq([{ 'id' => clinic.id }])
    end

    it 'shows the reason and goes back to the queue when its card is saved', :aggregate_failures do
      rejected.update!(rejection_reason: 'Не указана лицензия')
      moderator
      login_as(owner)
      get "/account/clinics/#{rejected.id}"
      expect(response.body).to include('Не указана лицензия', I18n.t('my_clinics.resubmit'))

      told = messages_to(moderator) do
        patch "/account/clinics/#{rejected.id}",
              params: { clinic: { name: 'Dent', city: 'Алматы', address: 'ул. Абая 10', phone: '+77030000413',
                                  email: 'dent@example.com', description: 'Лицензия 12345' } }
      end

      expect(rejected.reload).to be_pending
      expect(told.join).to include('новая клиника')
    end

    it 'tells the owner why, in the bot message' do
      pending = clinic_of('New', status: :pending)
      told = messages_to(owner) { pending.update!(status: :rejected, rejection_reason: 'Нет <лицензии>') }

      expect(told.join).to include('Нет &lt;лицензии&gt;')
    end
  end

  describe 'the price a clinic types' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:variant) do
      service = Service.create!(name: 'Консультация', category: 'Терапия', slug: 'konsultatsiya')
      ServiceVariant.create!(service:, name: 'Первичная')
    end

    before { login_as(owner) }

    def add(from, to = '')
      ClinicService.delete_all
      post "/account/clinics/#{clinic.id}/prices",
           params: { clinic_service: { service_variant_id: variant.id, price_from: from, price_to: to } }
      clinic.clinic_services.reload.first
    end

    it 'reads the ways people write tenge' do
      ['18000', '18 000', "18\u00a0000 ₸", '18000 тг', '18000.00', '18 000,00', '18,000', '18.000'].each do |text|
        expect(add(text)&.price_from).to eq(18_000), "for #{text.inspect}"
      end
    end

    it 'refuses ranges, huge, negative and non-numeric values, saving nothing', :aggregate_failures do
      ['15 000-20 000', 'от 15000', '18000000000', '-5000', '25 тыс', 'abc', '18000.50'].each do |text|
        expect(add(text)).to be_nil, "for #{text.inspect}"
        expect(flash[:alert]).to include(text)
      end
    end

    it 'refuses a huge number from the app without crashing' do
      input = { clinicId: clinic.id, serviceVariantId: variant.id, priceFrom: 1.8e10 }
      body = graphql_request(query: <<~GRAPHQL, variables: { input: })
        mutation($input: UpsertClinicServiceInput!) { upsertClinicService(input: $input) { errors { code } } }
      GRAPHQL

      expect(body.dig('data', 'upsertClinicService', 'errors')).to be_present
    end

    it 'sets the visit price of each dentist, shown to patients', :aggregate_failures do
      membership = join(clinic)
      patch "/account/memberships/#{membership.id}/price", params: { price: '12 000 ₸' }

      expect(membership.reload.consultation_price).to eq(12_000)
      expect(profile.reload.consultation_price_from).to eq(12_000)

      patch "/account/memberships/#{membership.id}/price", params: { price: '10-12' }
      expect(membership.reload.consultation_price).to eq(12_000)

      patch "/account/memberships/#{membership.id}/price", params: { price: '' }
      expect(membership.reload.consultation_price).to be_nil
    end

    it 'keeps the price from anyone who does not run the clinic' do
      membership = join(clinic)
      login_as(doctor_user)
      patch "/account/memberships/#{membership.id}/price", params: { price: '1' }

      expect(membership.reload.consultation_price).to be_nil
    end
  end

  describe 'finding each other' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'lets the owner find an approved dentist by name and invite them', :aggregate_failures do
      login_as(owner)
      get "/account/clinics/#{clinic.id}", params: { dentist_q: 'Ахметова Дина' }
      expect(response.body).to include('Динара Ахметова', I18n.t('team_search.invite'), "/account/join/#{clinic.id}")

      told = messages_to(doctor_user) do
        post "/account/clinics/#{clinic.id}/memberships", params: { dentist_profile_id: profile.id }
      end

      expect(profile.clinic_memberships.sole).to be_pending_dentist
      expect(told.join).to include('приглашает')
    end

    it 'lets a dentist ask from the link the clinic sends', :aggregate_failures do
      login_as(doctor_user)
      get "/account/join/#{clinic.id}"
      expect(response.body).to include(I18n.t('join.submit'))

      told = messages_to(owner) { post "/account/join/#{clinic.id}" }

      expect(profile.clinic_memberships.sole).to be_pending_clinic
      expect(told.join).to include('Динара Ахметова', 'Smile')
    end

    it 'never turns a working membership back into a request, which would close its visits', :aggregate_failures do
      membership = join(clinic)
      appointment = book(clinic:)
      login_as(doctor_user)
      post "/account/join/#{clinic.id}"
      login_as(owner)
      post "/account/clinics/#{clinic.id}/memberships", params: { dentist_profile_id: profile.id }

      expect(membership.reload).to be_active
      expect(appointment.reload).to be_pending
    end

    it 'does not let a stranger invite into a clinic' do
      login_as(patient)
      post "/account/clinics/#{clinic.id}/memberships", params: { dentist_profile_id: profile.id }

      expect(profile.clinic_memberships).to be_empty
    end

    it 'tells a dentist without a clinic how to ask for one' do
      login_as(doctor_user)
      get '/account/doctor'

      expect(response.body).to include(I18n.t('doctor.no_clinics'))
      expect(I18n.t('doctor.no_clinics')).to include('Запросить работу в клинике')
    end
  end

  describe 'messages' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    it 'tells the dentist the clinic took them, and that it took them off', :aggregate_failures do
      membership = join(clinic, status: :pending_clinic)
      membership.update!(confirmed_by_dentist_at: Time.current)

      expect(messages_to(doctor_user) { membership.confirm_by_clinic! }.join).to include('Smile', 'приняла')
      expect(messages_to(doctor_user) { membership.destroy! }.join).to include('Smile', 'убрала')
    end

    it 'tells the clinic a dentist accepted the invitation' do
      membership = join(clinic, status: :pending_dentist)
      membership.update!(confirmed_by_clinic_at: Time.current)

      expect(messages_to(owner) { membership.confirm_by_dentist! }.join).to include('Динара Ахметова', 'принял')
    end

    it 'tells owners about a new admin, and an admin about their removal', :aggregate_failures do
      second = User.create!(first_name: 'Жанна', telegram_id: 673_005, password: 'password123')
      invitation = ClinicAdminInvitation.issue!(clinic:, by: owner)
      accept = -> { Clinics::Services::AdminRights.new(second).accept(invitation.token) }

      expect(messages_to(owner, &accept).join).to include('Жанна', 'Smile')
      seat = clinic.clinic_admins.find_by!(user: second)
      remove = -> { Clinics::Services::AdminRights.new(owner).remove(seat) }
      expect(messages_to(second, &remove).join).to include('Smile')
    end

    it 'tells the dentist when an admin turns a request down', :aggregate_failures do
      join(clinic)
      appointment = book(clinic:)
      reject = lambda do
        Appointments::Services::StatusChange.new(user: owner, appointment:, status: 'rejected', source: 'web').call
      end

      told = messages_to(doctor_user, &reject)
      expect(told.join).to include('отклонила', 'Smile', 'Айгерим')
    end

    it 'names the clinic and links to the request in a new one', :aggregate_failures do
      join(clinic)
      appointment = nil
      told = messages_to(doctor_user) { appointment = book(clinic:) }

      expect(told.join).to include('Smile', "/account/inbox/#{appointment.id}")
    end
  end

  describe 'small things' do # rubocop:disable RSpec/MultipleMemoizedHelpers
    before { join(clinic) }

    it 'finds a dentist by a complaint, in either language, and by surname first', :aggregate_failures do
      ['зуб болит', 'Болит зуб', 'тіс', 'тісім ауырады', 'Ахметова Дина'].each do |query|
        expect(DentistProfile.search(query)).to include(profile), "for #{query.inspect}"
      end
      expect(DentistProfile.search('Зубов')).to be_empty
    end

    it 'keeps every clinic photo on a phone' do
      2.times do |index|
        clinic.photos.attach(io: StringIO.new(jpeg_with_exif), filename: "#{index}.jpg", content_type: 'image/jpeg')
      end
      get "/clinics/#{clinic.id}"
      get "/clinic/#{clinic.id}" if response.status != 200

      expect(response.body).not_to include('hidden gap-2 sm:grid')
    end

    it 'writes Kazakh month and weekday names in Kazakh', :aggregate_failures do
      expect(I18n.l(Date.new(2027, 1, 5), format: :long_day, locale: :kk)).to include('қаңтар')
      I18n.with_locale(:kk) { expect(OpeningHour.new(weekday: 2).weekday_name).to eq('сс') }
      expect(OpeningHour.new(weekday: 2).weekday_name).to eq('вт')
    end

    it 'says that «Вт–пт как понедельник» has not saved anything yet' do
      login_as(owner)
      patch "/account/clinics/#{clinic.id}/hours",
            params: { copy_monday: '1', week: { '1' => { '0' => { from: '09:00', to: '18:00' } } } }

      expect(response.body).to include(I18n.t('hours.copied'))
    end

    it 'refuses a picture with too many pixels', :aggregate_failures do
      huge = Vips::Image.black(9000, 9000).write_to_buffer('.png')

      [Dentists::Services::CasePhoto, Dentists::Services::DentistPhoto].each do |cleaner|
        result = cleaner.prepare(photo_upload(huge, filename: 'big.png', content_type: 'image/png'))
        expect(result[:content_type]).to eq('application/octet-stream')
      end
    end

    it 'says plainly that a file is not a photo' do
      login_as(doctor_user)
      post '/account/cases', params: { dentist_case: {
        title: 'Случай', consent: '1',
        photos: { '0' => { stage: 'before', view: 'front', image: photo_upload('not a picture') },
                  '1' => { stage: 'after', view: 'front', image: photo_upload } }
      } }

      expect(response.body).to include(I18n.t('account.cases.not_a_photo'))
      expect(response.body).not_to include('имеет неверное значение')
    end

    it 'shows how coordinates are written and stores a phone one way', :aggregate_failures do
      login_as(owner)
      card = { name: 'Smile', city: 'Алматы', address: 'ул. Абая 10', email: 'smile@example.com' }
      patch "/account/clinics/#{clinic.id}", params: { clinic: card.merge(phone: '8 (701) 123-45-67', coordinates: '43 76') }
      expect(response.body).to include('43.238949, 76.945465')

      patch "/account/clinics/#{clinic.id}", params: { clinic: card.merge(phone: '8 (701) 123-45-67') }
      expect(clinic.reload.phone).to eq('+77011234567')

      patch "/account/clinics/#{clinic.id}", params: { clinic: card.merge(phone: '329-00-00 доб. 2') }
      expect(clinic.reload.phone).to eq('329-00-00 доб. 2')
    end

    it 'says where to send the diploma' do
      previous = ENV.fetch('SUPPORT_WHATSAPP', nil)
      ENV['SUPPORT_WHATSAPP'] = '+77010000000'
      login_as(doctor_user)
      get '/account'

      expect(response.body).to include('https://wa.me/77010000000')
    ensure
      ENV['SUPPORT_WHATSAPP'] = previous
    end
  end
end
