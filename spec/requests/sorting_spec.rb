# frozen_string_literal: true

require 'rails_helper'

# Sorting and the price on a card are what turn a list into something you can
# choose from. The sort key is looked up in a whitelist, never interpolated.
RSpec.describe 'Sorting and prices', type: :request do
  let!(:clinic) do
    Clinic.create!(
      name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
      phone: '+77030000040', email: 'sorting@example.com', status: :approved
    )
  end

  def create_dentist(name:, phone:, experience:, price: nil, rating: nil)
    user = User.create!(
      phone:, email: "dentist-#{phone.delete('+')}@example.com", first_name: name, last_name: 'Тестовый',
      password: 'password123', password_confirmation: 'password123'
    )
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: experience)
    ClinicMembership.create!(
      clinic:, dentist_profile: profile, status: :active, consultation_price: price,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )
    if rating
      appointment = Appointment.create!(patient: user, dentist_profile: profile, clinic:,
                                        requested_at: 3.days.ago, status: :completed)
      Review.create!(author: user, appointment:, reviewable: profile, rating:)
    end
    profile
  end

  def names_in_order
    response.body.scan(/([А-Яа-яЁё]+) Тестовый/).flatten
  end

  it 'caches the cheapest active price on the dentist' do
    profile = create_dentist(name: 'Дешёвый', phone: '+77040000001', experience: 1, price: 9000)
    other = Clinic.create!(
      name: 'Вторая', description: 'x', city: 'Алматы', address: 'ул. Сатпаева 2',
      phone: '+77030000041', email: 'second@example.com', status: :approved
    )
    ClinicMembership.create!(
      clinic: other, dentist_profile: profile, status: :active, consultation_price: 5000,
      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current
    )

    expect(profile.reload.consultation_price_from).to eq(5000)
  end

  it 'ignores prices from memberships that are not active' do
    profile = create_dentist(name: 'Ждущий', phone: '+77040000002', experience: 1, price: 7000)
    profile.clinic_memberships.first.update!(status: :pending_clinic)

    expect(profile.reload.consultation_price_from).to be_nil
  end

  it 'shows the price on the card, and says so when there is none' do
    create_dentist(name: 'Ценный', phone: '+77040000003', experience: 5, price: 12_500)
    create_dentist(name: 'Безценный', phone: '+77040000004', experience: 5)

    get '/dentists/almaty'

    expect(response.body).to include('от 12 500 ₸')
    expect(response.body).to include('Цена по запросу')
  end

  it 'sorts by price, cheapest first, with unpriced dentists last' do
    create_dentist(name: 'Дорогой', phone: '+77040000005', experience: 1, price: 30_000)
    create_dentist(name: 'Средний', phone: '+77040000006', experience: 1, price: 10_000)
    create_dentist(name: 'Безцены', phone: '+77040000007', experience: 1)

    get '/dentists/almaty', params: { sort: 'price' }

    expect(names_in_order).to eq(%w[Средний Дорогой Безцены])
  end

  it 'sorts by experience, longest first' do
    create_dentist(name: 'Молодой', phone: '+77040000008', experience: 2)
    create_dentist(name: 'Опытный', phone: '+77040000009', experience: 20)

    get '/dentists/almaty', params: { sort: 'experience' }

    expect(names_in_order).to eq(%w[Опытный Молодой])
  end

  it 'sorts by rating, best first, with unrated dentists last' do
    create_dentist(name: 'Хороший', phone: '+77040000010', experience: 1, rating: 5)
    create_dentist(name: 'Средненький', phone: '+77040000011', experience: 1, rating: 3)
    create_dentist(name: 'Неоценённый', phone: '+77040000012', experience: 1)

    get '/dentists/almaty', params: { sort: 'rating' }

    expect(names_in_order).to eq(%w[Хороший Средненький Неоценённый])
  end

  it 'ignores a sort key it does not know instead of failing' do
    create_dentist(name: 'Любой', phone: '+77040000013', experience: 1)

    get '/dentists/almaty', params: { sort: 'rating; DROP TABLE users' }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Любой Тестовый')
  end

  it 'keeps the sort while paging and filtering' do
    (Paginated::DEFAULT_PER_PAGE + 1).times do |index|
      create_dentist(name: "Врач#{index}", phone: format('+7705000%04d', index), experience: index, price: 1000 + index)
    end

    get '/dentists/almaty', params: { sort: 'price' }

    expect(response.body).to match(%r{href="/dentists/almaty\?[^"]*sort=price})
  end
end
