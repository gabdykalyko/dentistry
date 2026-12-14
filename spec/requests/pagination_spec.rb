# frozen_string_literal: true

require 'rails_helper'

# Lists used to return everything. On seed data that looks fine; on a city's
# worth of dentists it is a slow page and a huge document.
RSpec.describe 'Pagination', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000020', email: 'paginated@example.com', status: :approved
    )
  end

  def create_dentists(count)
    Array.new(count) do |index|
      user = User.create!(
        phone: format('+7702000%04d', index), email: "paginated-#{index}@example.com",
        first_name: 'Врач', last_name: format('Номер%02d', index),
        password: 'password123', password_confirmation: 'password123'
      )
      profile = DentistProfile.create!(user:, status: :approved, years_of_experience: index)
      ClinicMembership.create!(
        clinic:, dentist_profile: profile, status: :active,
        confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
      )
      profile
    end
  end

  it 'shows one page worth of dentists and offers the next' do
    create_dentists(Paginated::DEFAULT_PER_PAGE + 3)

    get '/dentists/almaty'

    expect(response.body.scan('data-dentist-card').size).to eq(Paginated::DEFAULT_PER_PAGE)
    expect(response.body).to include(I18n.t('pagination.position', page: 1, total: 2))
    expect(response.body).to include('rel="next"')
    expect(response.body).not_to include('rel="prev"')
  end

  it 'reports the full count, not the page size' do
    total = Paginated::DEFAULT_PER_PAGE + 3
    create_dentists(total)

    get '/dentists/almaty'

    expect(response.body).to include(I18n.t('dentists.index.summary.count', count: total))
  end

  it 'shows the rest on the second page' do
    create_dentists(Paginated::DEFAULT_PER_PAGE + 3)

    get '/dentists/almaty', params: { page: 2 }

    expect(response.body.scan('data-dentist-card').size).to eq(3)
    expect(response.body).to include('Страница 2 из 2')
    expect(response.body).to include('rel="prev"')
    expect(response.body).not_to include('rel="next"')
  end

  it 'keeps the page in the canonical URL, so page 2 is not declared a copy of page 1' do
    create_dentists(Paginated::DEFAULT_PER_PAGE + 3)

    get '/dentists/almaty', params: { page: 2 }

    expect(response.body).to include('rel="canonical" href="http://www.example.com/dentists/almaty?page=2"')
  end

  it 'keeps the filters when paging' do
    create_dentists(Paginated::DEFAULT_PER_PAGE + 3)

    get '/dentists/almaty', params: { query: 'Врач' }

    expect(response.body).to match(%r{href="/dentists/almaty\?[^"]*page=2})
    expect(response.body).to match(%r{href="/dentists/almaty\?[^"]*query=})
  end

  it '404s past the last page instead of serving empty pages forever' do
    create_dentists(3)

    get '/dentists/almaty', params: { page: 99 }

    expect(response).to have_http_status(:not_found)
  end

  it 'still renders an empty result set on page 1' do
    get '/dentists/almaty', params: { query: 'нетакогоникогда' }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(I18n.t('dentists.index.empty_title'))
  end

  it 'paginates the clinic list too' do
    (Paginated::DEFAULT_PER_PAGE + 1).times do |index|
      Clinic.create!(
        name: format('Клиника %02d', index), description: 'x', city: 'Астана', address: 'ул. Кенесары 1',
        phone: format('+7703000%04d', index), email: "clinic-#{index}@example.com", status: :approved
      )
    end

    get '/clinics/astana'

    expect(response.body).to include(I18n.t('pagination.position', page: 1, total: 2))
  end
end
