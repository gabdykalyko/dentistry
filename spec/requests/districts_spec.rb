# frozen_string_literal: true

require 'rails_helper'

# A district narrows a city, which for Almaty is the difference between a
# usable list and a list of the whole city. It is a refinement, so it lives in
# the query string: a third path segment would multiply thin pages.
RSpec.describe 'District filter', type: :request do
  let!(:bostandyk) do
    Clinic.create!(
      name: 'Бостандык Дентал', description: 'x', city: 'Алматы', district: 'Бостандыкский район',
      address: 'ул. Абая 150', phone: '+77030000070', email: 'bostandyk@example.com', status: :approved
    )
  end
  let!(:medeu) do
    Clinic.create!(
      name: 'Family Dental', description: 'x', city: 'Алматы', district: 'Медеуский район',
      address: 'пр. Достык 5', phone: '+77030000071', email: 'medeu@example.com', status: :approved
    )
  end
  let!(:no_district) do
    Clinic.create!(
      name: 'Без района', description: 'x', city: 'Алматы',
      address: 'ул. Розыбакиева 1', phone: '+77030000072', email: 'nowhere@example.com', status: :approved
    )
  end

  def add_dentist(clinic:, name:, phone:)
    user = User.create!(
      phone:, email: "d-#{phone.delete('+')}@example.com", first_name: name, last_name: 'Районный',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 3)
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    profile
  end

  it 'derives a slug so Cyrillic stays out of the URL' do
    expect(bostandyk.district_slug).to eq('bostandykskiy-rayon')
  end

  it 'lists the districts of one city, alphabetically, ignoring clinics without one' do
    expect(Clinic.districts_by_slug('almaty').values).to eq(['Бостандыкский район', 'Медеуский район'])
  end

  # There is no "all cities" listing any more — the city is chosen once in the
  # header — so what is worth checking is that a city nobody has filled in
  # districts for shows no district control at all.
  it 'offers the filter only in a city that has districts' do
    Clinic.create!(
      name: 'Астана Дентал', description: 'x', city: 'Астана', address: 'ул. Кенесары 1',
      phone: '+77030000099', email: 'astana@example.com', status: :approved
    )

    get '/clinics/astana'
    expect(response.body).not_to include('Все районы')

    get '/clinics/almaty'
    expect(response.body).to include('Все районы', 'Бостандыкский район')
  end

  it 'narrows the clinic list to one district' do
    get '/clinics/almaty', params: { district: 'medeuskiy-rayon' }

    expect(response.body).to include('Family Dental')
    expect(response.body).not_to include('Бостандык Дентал')
    expect(response.body).to include(I18n.t('clinics.index.count', count: 1))
  end

  it 'narrows the dentist list by the district of the clinic they work at' do
    add_dentist(clinic: bostandyk, name: 'Бостандыкский', phone: '+77060000001')
    add_dentist(clinic: medeu, name: 'Медеуский', phone: '+77060000002')

    get '/dentists/almaty', params: { district: 'bostandykskiy-rayon' }

    expect(response.body).to include('Бостандыкский Районный')
    expect(response.body).not_to include('Медеуский Районный')
  end

  it 'ignores a district that does not belong to the city' do
    get '/clinics/almaty', params: { district: 'esilskiy-rayon' }

    expect(response.body).to include(I18n.t('clinics.index.count', count: 3))
  end

  it 'shows the district on the card and the profile' do
    get '/clinics/almaty'
    expect(response.body).to include('Бостандыкский район, ул. Абая 150')

    get "/clinic/#{bostandyk.id}"
    expect(response.body).to include('Бостандыкский район')
  end

  it 'keeps the district while paging' do
    (Paginated::DEFAULT_PER_PAGE + 1).times do |index|
      Clinic.create!(
        name: "Клиника #{index}", description: 'x', city: 'Алматы', district: 'Бостандыкский район',
        address: 'ул. Абая 1', phone: format('+7707000%04d', index),
        email: "paged-#{index}@example.com", status: :approved
      )
    end

    get '/clinics/almaty', params: { district: 'bostandykskiy-rayon' }

    expect(response.body).to match(%r{href="/clinics/almaty\?[^"]*district=bostandykskiy-rayon})
  end
end
