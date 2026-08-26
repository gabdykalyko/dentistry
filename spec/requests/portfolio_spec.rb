# frozen_string_literal: true

require 'rails_helper'

# Cases are moderated content that the profile page used to render regardless of
# status. They are also the most persuasive thing on a profile after reviews.
RSpec.describe 'Dentist portfolio', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000120', email: 'cases@example.com', status: :approved
    )
  end
  let!(:dentist) do
    user = User.create!(
      phone: '+77030000121', email: 'cases-dentist@example.com', first_name: 'Врач', last_name: 'Работящий',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 8)
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end

  def add_case(title:, status: :approved, procedure_type: nil, description: nil, completed_at: nil)
    DentistCase.create!(dentist_profile: dentist, title:, status:, procedure_type:, description:, completed_at:)
  end

  it 'shows an approved case with everything it knows' do
    add_case(title: 'Имплантация двух зубов', procedure_type: 'Установка импланта',
             description: 'Два импланта за один визит', completed_at: Date.new(2026, 5, 12))

    get "/dentist/#{dentist.id}"

    expect(response.body).to include('Работы', 'Имплантация двух зубов')
    expect(response.body).to include('Два импланта за один визит')
    expect(response.body).to include('Завершено 12.05.2026')
  end

  it 'hides a case that has not been through moderation' do
    add_case(title: 'Ждёт проверки', status: :pending)
    add_case(title: 'Отклонён', status: :rejected)

    get "/dentist/#{dentist.id}"

    expect(response.body).not_to include('Ждёт проверки', 'Отклонён')
    expect(response.body).not_to include('Работы')
  end

  it 'links a procedure to its landing page when one exists' do
    Service.create!(name: 'Установка импланта', category: 'Имплантология')
    add_case(title: 'Имплантация', procedure_type: 'Установка импланта')

    get "/dentist/#{dentist.id}"

    expect(response.body).to include('href="/procedures/almaty/ustanovka-implanta"')
  end

  it 'still names a procedure nobody offers as a service' do
    add_case(title: 'Редкий случай', procedure_type: 'Экзотическая процедура')

    get "/dentist/#{dentist.id}"

    expect(response.body).to include('Экзотическая процедура')
    expect(response.body).not_to include('href="/procedures/almaty/ekzoticheskaya-procedura"')
  end

  it 'says nothing at all when there are no cases' do
    get "/dentist/#{dentist.id}"

    expect(response.body).not_to include('Работы')
  end

  it 'puts the newest completed case first' do
    add_case(title: 'Старая работа', completed_at: 2.years.ago)
    add_case(title: 'Свежая работа', completed_at: 1.month.ago)

    get "/dentist/#{dentist.id}"

    expect(response.body.index('Свежая работа')).to be < response.body.index('Старая работа')
  end
end
