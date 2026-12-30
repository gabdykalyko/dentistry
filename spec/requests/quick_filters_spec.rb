# frozen_string_literal: true

require 'rails_helper'

# The chips over the list narrow it in one tap (price, rating, before/after
# work, children), the line above the cards sums up the prices, and a card's
# price is the one at the clinic it names.
RSpec.describe 'Quick filters and the price line', type: :request do
  let!(:almaty) do
    Clinic.create!(name: 'Улыбка', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030000601', email: 'quick-almaty@example.com', status: :approved)
  end
  let!(:astana) do
    Clinic.create!(name: 'Столица', description: 'x', city: 'Астана', address: 'пр. Мангилик Ел 1',
                   phone: '+77030000602', email: 'quick-astana@example.com', status: :approved)
  end
  let!(:cheap) { create_dentist('Дешёвый', phone: '+77040000601', price: 8_000) }
  let!(:dear) { create_dentist('Дорогой', phone: '+77040000602', price: 20_000, rating: 5) }
  let!(:middle) { create_dentist('Средний', phone: '+77040000603', price: 12_000, rating: 3) }

  def create_dentist(name, phone:, price:, rating: nil)
    user = User.create!(phone:, email: "quick-#{phone.delete('+')}@example.com", first_name: name, last_name: 'Быстров',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: 4)
    ClinicMembership.create!(clinic: almaty, dentist_profile: profile, status: :active, consultation_price: price,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    review(profile, rating) if rating
    profile
  end

  def review(profile, rating)
    appointment = Appointment.create!(patient: profile.user, dentist_profile: profile, clinic: almaty,
                                      requested_at: 3.days.ago, status: :completed)
    Review.create!(author: profile.user, appointment:, reviewable: profile, rating:)
  end

  def names
    response.body.scan(/([А-Яа-яЁё]+) Быстров/).flatten.uniq.sort
  end

  it 'keeps only the dentists whose visit costs no more than the cap' do
    get '/dentists/almaty', params: { price_max: 10_000 }

    expect(names).to eq(%w[Дешёвый])
  end

  # The chips are links: a screen reader hears «current», which a link may
  # carry; «pressed» belongs to buttons only and may stay unsaid.
  it 'marks the chosen chip as current, not as a pressed button' do
    get '/dentists/almaty', params: { price_max: 10_000 }

    chosen = response.parsed_body.css('.chip-row a[aria-current="true"]').map { |link| link.text.strip }
    expect(chosen).to eq(['До 10 000 ₸'])
    expect(response.parsed_body.css('[aria-pressed]')).to be_empty
  end

  it 'keeps only the dentists rated 4.5 and above, with reviews behind it' do
    get '/dentists/almaty', params: { rating_min: 4.5 }

    expect(names).to eq(%w[Дорогой])
  end

  it 'keeps only the dentists with published before/after work' do
    DentistCase.create!(dentist_profile: middle, title: 'Виниры', status: :approved)
    DentistCase.create!(dentist_profile: cheap, title: 'На модерации', status: :pending)

    get '/dentists/almaty', params: { with_cases: '1' }

    expect(names).to eq(%w[Средний])
  end

  it 'keeps only the dentists who see children' do
    cheap.specializations << Specialization.create!(name: 'Детский стоматолог', slug: 'detskiy-stomatolog')

    get '/dentists/almaty', params: { kids: '1' }

    expect(names).to eq(%w[Дешёвый])
    expect(response.body).to include(I18n.t('dentists.card.kids'))
  end

  it 'turns an empty result into a way forward: clear the filters or suggest a dentist' do
    get '/dentists/almaty', params: { with_cases: '1' }

    expect(names).to be_empty
    expect(response.body).to include(I18n.t('empty.suggest_dentist'), 'href="/dentists/almaty"')
  end

  it 'ignores a value nobody offered, rather than filtering by it' do
    get '/dentists/almaty', params: { price_max: 1, rating_min: 11 }

    expect(names).to eq(%w[Дешёвый Дорогой Средний])
  end

  it 'sums up the count and the prices of the whole result above the cards' do
    get '/dentists/almaty'

    summary = response.parsed_body.at_css('[data-listing-summary]').text.squish
    expect(summary).to include(I18n.t('dentists.index.summary.count', count: 3))
    expect(summary).to include(I18n.t('dentists.index.summary.range', from: '8 000 ₸', to: '20 000 ₸'))
    expect(summary).to include(I18n.t('dentists.index.summary.average', price: '13 300 ₸'))
  end

  # The cached `consultation_price_from` is the cheapest across every city: a
  # dentist who also sees patients in Astana for less showed that price on an
  # Almaty card, next to an Almaty clinic that charges more.
  it 'prices a card at the clinic it names, not the cheapest in another city' do
    ClinicMembership.create!(clinic: astana, dentist_profile: middle, status: :active, consultation_price: 9_000,
                             confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)

    get '/dentists/almaty'

    card = response.parsed_body.css('[data-dentist-card]').find { |node| node.text.include?('Средний') }
    expect(card.text.squish).to include('от 12 000 ₸')
    expect(card.text).not_to include('9 000')
  end
end
