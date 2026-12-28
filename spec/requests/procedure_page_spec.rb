# frozen_string_literal: true

require 'rails_helper'

# A procedure page answers the patient's question in one list: who does this,
# where, for how much, and when. The price on each card is the price of the
# procedure at that dentist's clinic, not the price of a visit.
RSpec.describe 'Procedure page', type: :request do
  let!(:service) { Service.create!(name: 'Лечение кариеса', category: 'Терапия') }
  let!(:cheap) { clinic('Эконом Дент', phone: '+77030000101') }
  let!(:dear) { clinic('Премиум Дент', phone: '+77030000102') }
  let!(:aigul) { dentist('Айгуль', phone: '+77030000111', clinic: dear, experience: 20) }
  let!(:bolat) { dentist('Болат', phone: '+77030000112', clinic: cheap, experience: 3) }

  def clinic(name, phone:)
    Clinic.create!(name:, description: 'Клиника', city: 'Алматы', address: "#{name}, ул. Абая 1",
                   phone:, email: "#{phone.delete('+')}@example.com", status: :approved)
  end

  def dentist(first_name, phone:, clinic:, experience: 5)
    user = User.create!(phone:, email: "#{phone.delete('+')}@example.com", first_name:, last_name: 'Тест',
                        password: 'password123', password_confirmation: 'password123')
    profile = DentistProfile.create!(user:, status: :approved, years_of_experience: experience,
                                     specializations: [Specialization.find_or_create_by!(name: 'Терапевт')])
    membership = ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                                          confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    (0..6).each { |weekday| WorkSchedule.create!(clinic_membership: membership, weekday:, starts_at: '09:00', ends_at: '18:00') }
    profile
  end

  before do
    ClinicService.create!(clinic: cheap, service:, price_from: 8_000)
    ClinicService.create!(clinic: dear, service:, price_from: 25_000, price_to: 40_000)
  end

  it 'shows one list of dentists with the price of the procedure, and no separate clinics column' do
    get '/procedures/almaty/lechenie-kariesa'

    expect(response.body).to include('Айгуль Тест', 'Болат Тест')
    expect(response.body).to include('от 8 000 ₸', 'от 25 000 ₸')
    expect(response.body).not_to include('Клиники и цены')
  end

  it 'names the clinic where the dentist does the procedure, with its free times' do
    get '/procedures/almaty/lechenie-kariesa'

    card = response.body[%r{<article data-dentist-card.*?Болат Тест.*?</article>}m]
    expect(card).to include('Эконом Дент', 'data-slot-at')
  end

  it 'sorts by the price of the procedure, not of the visit' do
    get '/procedures/almaty/lechenie-kariesa', params: { sort: 'price' }

    expect(response.body.index('Болат Тест')).to be < response.body.index('Айгуль Тест')
  end

  it 'marks the chosen sort for screen readers' do
    get '/procedures/almaty/lechenie-kariesa', params: { sort: 'price' }

    expect(response.body).to match(/aria-current="true"[^>]*>\s*#{I18n.t('filters.sort_price')}/)
  end

  it 'sorts by experience' do
    get '/procedures/almaty/lechenie-kariesa', params: { sort: 'experience' }

    expect(response.body.index('Айгуль Тест')).to be < response.body.index('Болат Тест')
  end

  it 'uses the cheapest of a dentist\'s clinics' do
    second = ClinicMembership.create!(clinic: cheap, dentist_profile: aigul, status: :active,
                                      confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    WorkSchedule.create!(clinic_membership: second, weekday: Date.current.wday, starts_at: '09:00', ends_at: '18:00')

    get '/procedures/almaty/lechenie-kariesa'

    card = response.body[%r{<article data-dentist-card.*?Айгуль Тест.*?</article>}m]
    expect(card).to include('Эконом Дент', 'от 8 000 ₸')
  end

  it 'leaves out dentists whose clinics do not offer the procedure' do
    other = clinic('Другая', phone: '+77030000103')
    dentist('Чингиз', phone: '+77030000113', clinic: other)

    get '/procedures/almaty/lechenie-kariesa'

    expect(response.body).not_to include('Чингиз Тест')
  end

  it 'costs the same number of queries for two dentists as for six' do
    get '/procedures/almaty/lechenie-kariesa' # warm up caches and the route

    count = lambda do
      queries = 0
      callback = ->(*, payload) { queries += 1 unless payload[:name] == 'SCHEMA' || payload[:cached] }
      ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') do
        get '/procedures/almaty/lechenie-kariesa'
      end
      queries
    end

    with_two = count.call
    4.times { |index| dentist("Врач#{index}", phone: "+7703000012#{index}", clinic: cheap) }
    with_six = count.call

    expect(with_six).to eq(with_two)
  end

  describe 'the guide above the list' do
    before do
      service.update!(guide_reviewed_at: Time.current,
                      guide_about_ru: "Кариес — разрушение эмали.\n\nНа ранней стадии хватает реминерализации.",
                      guide_stages_ru: "1. Осмотр\n2. Анестезия\n- Пломба", guide_duration_ru: '30–60 минут',
                      guide_visits_ru: 'Обычно 1 визит',
                      guide_faq_ru: "Больно ли?\nНет, под анестезией.\n\nСколько служит пломба?\nОбычно 5–10 лет.",
                      guide_about_kk: 'Кариес — кіреукенің бұзылуы.')
    end

    it 'explains the procedure, its stages, duration and visits, and answers the usual questions' do
      get '/procedures/almaty/lechenie-kariesa'

      page = response.parsed_body
      expect(page.text).to include('Кариес — разрушение эмали.', 'На ранней стадии хватает реминерализации.')
      expect(page.css('#guide-stages ~ ol li').map { |item| item.text.squish }).to eq(['1 Осмотр', '2 Анестезия', '3 Пломба'])
      expect(page.text).to include('30–60 минут', 'Обычно 1 визит', 'Больно ли?', 'Нет, под анестезией.')
      expect(page.text.index('Частые вопросы')).to be < page.text.index('Айгуль Тест')
    end

    it 'gives search engines the questions as an FAQ' do
      get '/procedures/almaty/lechenie-kariesa'

      faq = response.parsed_body.css('script[type="application/ld+json"]').map { |tag| JSON.parse(tag.text) }
                    .find { |data| data['@type'] == 'FAQPage' }
      expect(faq['mainEntity'].pluck('name')).to eq(['Больно ли?', 'Сколько служит пломба?'])
    end

    it "works out the city's price range from the clinics' own prices" do
      get '/procedures/almaty/lechenie-kariesa'

      # The numbers do not break across lines, so their spaces are non-breaking.
      expect(response.body).to include("8\u00A0000\u00A0₸ — 40\u00A0000\u00A0₸", 'по ценам 2 клиник')
    end

    it 'uses the Kazakh text on the Kazakh page and the Russian one where there is none' do
      get '/kk/procedures/almaty/lechenie-kariesa'

      expect(response.body).to include('Кариес — кіреукенің бұзылуы.', '30–60 минут', 'Жиі қойылатын сұрақтар')
      expect(response.body).not_to include('Кариес — разрушение эмали.')
    end

    it 'leaves the guide to the first page of the list' do
      stub_const('Dentists::Services::Listing::PER_PAGE', 1)

      get '/procedures/almaty/lechenie-kariesa', params: { page: 2 }

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include('Кариес — разрушение эмали.', 'Частые вопросы')
    end
  end

  it 'shows neither a guide nor a range for a procedure with no text and no prices' do
    other = Service.create!(name: 'Отбеливание', category: 'Эстетика')

    get "/procedures/almaty/#{other.slug}"

    expect(response.body).not_to include(I18n.t('procedures.guide.choose'), I18n.t('procedures.guide.faq'))
  end
end
