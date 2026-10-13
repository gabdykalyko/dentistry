# frozen_string_literal: true

require 'rails_helper'

# A dentist publishes their own clinical cases: photos by stage and view, the
# patient's consent confirmed, and moderation until they have earned trust.
RSpec.describe 'A dentist\'s cases', type: :request do
  let!(:user) do
    User.create!(phone: '+77030000301', email: 'case-author@example.com', first_name: 'Асель', last_name: 'Нурланова',
                 password: 'password123', password_confirmation: 'password123')
  end
  let!(:dentist) { DentistProfile.create!(user:, status: :approved, years_of_experience: 6) }
  let!(:service) { Service.create!(name: 'Установка импланта', category: 'Имплантология') }

  def submit(photos: { 0 => %w[before front], 1 => %w[after front] }, consent: '1', **fields)
    rows = photos.transform_values { |(stage, view)| { stage:, view:, image: photo_upload } }
    post '/account/cases', params: {
      dentist_case: { title: 'Два импланта', service_id: service.id, visits_count: 3, consent:, photos: rows, **fields }
    }
  end

  def approved_case(title)
    DentistCase.create!(dentist_profile: dentist, title:, status: :approved)
  end

  before { login_as(user) }

  it 'sends a new dentist\'s case to moderation, with its photos by stage and view' do
    submit

    dentist_case = dentist.dentist_cases.sole
    expect(response).to redirect_to('/account/cases')
    expect(dentist_case).to be_pending
    expect(dentist_case.consent_confirmed_at).to be_present
    expect(dentist_case.photos.map { |photo| [photo.stage, photo.view] }).to eq([%w[before front], %w[after front]])
  end

  it 'stores the photos without the phone\'s metadata or the original file name' do
    submit

    photo = dentist.dentist_cases.sole.photos.first
    expect(photo.image.blob.download).not_to include(CasePhotoFixtures::CAMERA)
    expect(photo.image.filename.to_s).to start_with('case-photo-')
  end

  it 'publishes straight away once the dentist has three approved cases' do
    3.times { |index| approved_case("Работа #{index}") }

    submit

    expect(dentist.dentist_cases.order(:created_at).last).to be_approved
  end

  it 'goes back to moderation after a recent rejection' do
    3.times { |index| approved_case("Работа #{index}") }
    DentistCase.create!(dentist_profile: dentist, title: 'Лицо в кадре', status: :rejected, reviewed_at: 1.week.ago)

    submit

    expect(dentist.dentist_cases.order(:created_at).last).to be_pending
  end

  it 'refuses a case without the patient\'s consent' do
    submit(consent: '0')

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('Согласие пациента нужно подтвердить')
    expect(dentist.dentist_cases).to be_empty
  end

  it 'needs a before and an after' do
    submit(photos: { 0 => %w[before front], 1 => %w[during front] })

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('Нужно хотя бы одно фото «до» и одно «после».')
  end

  it 'rejects a stage or view that is not on the list instead of failing' do
    submit(photos: { 0 => %w[before front], 1 => %w[after ceiling] })

    expect(response).to have_http_status(:unprocessable_content)
    expect(dentist.dentist_cases).to be_empty
  end

  it 'lists the dentist\'s cases with their status' do
    approved_case('Виниры')

    get '/account/cases'

    expect(response.body).to include('Виниры', I18n.t('account.cases.status.approved'))
  end

  it 'lets the dentist delete their own case and nobody else\'s' do
    own = approved_case('Своя')
    other_user = User.create!(phone: '+77030000302', email: 'other@example.com', first_name: 'Другой', last_name: 'Врач',
                              password: 'password123', password_confirmation: 'password123')
    others = DentistCase.create!(dentist_profile: DentistProfile.create!(user: other_user, status: :approved),
                                 title: 'Чужая', status: :approved)

    delete "/account/cases/#{own.id}"
    expect(DentistCase.exists?(own.id)).to be(false)

    delete "/account/cases/#{others.id}"
    expect(response).to have_http_status(:not_found)
    expect(DentistCase.exists?(others.id)).to be(true)
  end

  it 'keeps a patient out' do
    patient = User.create!(phone: '+77030000303', email: 'patient@example.com', first_name: 'Пациент', last_name: 'Тест',
                           password: 'password123', password_confirmation: 'password123')
    login_as(patient)

    get '/account/cases/new'

    expect(response).to redirect_to('/')
  end

  it 'shows the rules next to the form' do
    get '/account/cases/new'

    expect(response.body).to include(I18n.t('case_rules.forbidden.short').first, 'href="/cases/rules"')
  end
end
