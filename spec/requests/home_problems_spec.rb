# frozen_string_literal: true

require 'rails_helper'

# The home page offers problems ("Болит зуб") before specialities, because a
# patient knows what hurts, not who treats it.
RSpec.describe 'Home page problems', type: :request do
  def problems
    response.body[%r{<nav aria-labelledby="home-problems".*?</nav>}m].to_s
  end

  before do
    Clinic.create!(name: 'Smile City', description: 'Клиника', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000201', email: 'problems@example.com', status: :approved)
    Specialization.create!(name: 'Терапевт')
    Specialization.create!(name: 'Имплантолог')
  end

  it 'sends a problem to the dentists of the speciality that treats it' do
    get '/'

    expect(response.body).to include(I18n.t('home.problems.heading'), I18n.t('home.problems.toothache'))
    expect(problems).to include('href="/dentists/almaty/terapevt"')
  end

  it 'prefers the procedure page when the catalogue has the procedure' do
    Service.create!(name: 'Установка импланта', category: 'Имплантология')

    get '/'

    expect(problems).to include('href="/procedures/almaty/ustanovka-implanta"')
    expect(problems).not_to include('href="/dentists/almaty/implantolog"')
  end

  it 'falls back to the speciality when the procedure is missing' do
    get '/'

    expect(problems).to include('href="/dentists/almaty/implantolog"')
  end

  it 'leaves out a problem whose speciality and procedure do not exist' do
    get '/'

    expect(problems).not_to include(I18n.t('home.problems.bite'))
  end

  it 'speaks Kazakh under /kk' do
    get '/kk'

    expect(response.body).to include(I18n.t('home.problems.toothache', locale: :kk))
    expect(problems).to include('href="/kk/dentists/almaty/terapevt"')
  end
end
