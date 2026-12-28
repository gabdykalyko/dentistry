# frozen_string_literal: true

require 'rails_helper'

# The first screen is one column: heading, search, problems and counters. No
# single dentist's face, work or free time stands on it above the others.
RSpec.describe 'Home page first screen', type: :request do
  before do
    clinic = Clinic.create!(name: 'Дент', description: 'x', city: 'Алматы', address: 'ул. Абая 1',
                            phone: '+77030001601', email: 'first-screen@example.com', status: :approved)
    user = User.create!(phone: '+77030001602', first_name: 'Айгуль', last_name: 'Тест', password: 'password123',
                        password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved)
    profile.photo.attach(io: StringIO.new('photo'), filename: 'face.jpg', content_type: 'image/jpeg', identify: false)
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '00:00', ends_at: '23:30') }
  end

  def first_screen
    response.parsed_body.at_css('main > section')
  end

  it 'has the search and the counters and no dentist on it' do
    get '/'

    expect(first_screen.at_css('form input[name="query"]')).to be_present
    expect(first_screen.at_css('dl')).to be_present
    expect(first_screen.css('img')).to be_empty
    expect(first_screen.text).not_to include('Айгуль Тест')
  end

  it 'leaves the free times right below, the dentist among them' do
    get '/'

    below = response.parsed_body.css('main > section')[1]
    expect(below['aria-labelledby']).to eq('free-now')
    expect(below.text).to include('Айгуль Тест')
  end

  it 'is the same in Kazakh' do
    get '/kk'

    expect(first_screen.text).to include(I18n.t('home.hero.lead', locale: :kk))
    expect(first_screen.css('img')).to be_empty
  end
end
