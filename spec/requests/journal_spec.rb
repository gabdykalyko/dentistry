# frozen_string_literal: true

require 'rails_helper'

# The journal: medical posts only once a dentist has checked them, every
# article carrying a disclaimer and ending with the dentists who treat it.
RSpec.describe 'Journal', type: :request do
  let!(:clinic) do
    Clinic.create!(name: 'Smile City', description: 'x', city: 'Алматы', address: 'ул. Абая 10',
                   phone: '+77030001201', email: 'journal@example.com', status: :approved)
  end
  let!(:specialization) { Specialization.create!(name: 'Терапевт') }
  let!(:reviewer) do
    user = User.create!(phone: '+77030001202', first_name: 'Асем', last_name: 'Жанова',
                        password: 'password123', password_confirmation: 'password123')
    DentistProfile.create!(user:, status: :approved, specializations: [specialization]).tap do |profile|
      ClinicMembership.create!(clinic:, dentist_profile: profile, status: :active,
                               confirmed_by_clinic_at: Time.current, confirmed_by_dentist_at: Time.current)
    end
  end

  def article(title, **attributes)
    Post.create!(kind: :article, title:, summary: 'Коротко', body: '<h2>Что это</h2><p>Текст статьи.</p>',
                 status: :published, reviewed_by_dentist: reviewer, specialization:, **attributes)
  end

  it 'does not publish an article nobody checked' do
    post = Post.new(kind: :article, title: 'Без проверки', status: :published)

    expect(post).not_to be_valid
    expect(post.errors[:reviewed_by_dentist]).to be_present
  end

  it 'lists live posts and hides drafts' do
    article('Кариес: что это')
    Post.create!(kind: :article, title: 'Черновик', status: :draft)
    Post.create!(kind: :news, title: 'Запись из приложения', status: :published)

    get '/journal'

    expect(response.body).to include('Кариес: что это', 'Запись из приложения', 'Асем Жанова')
    expect(response.body).not_to include('Черновик')
  end

  it 'shows an article with who checked it, a disclaimer, and the dentists who treat it' do
    article('Кариес: что это')

    get "/journal/#{Slug.call('Кариес: что это')}"

    expect(response.body).to include('Текст статьи.', I18n.t('journal.reviewed_by'), I18n.t('journal.disclaimer'))
    expect(response.body).to include(I18n.t('journal.related', city: 'Алматы'), 'data-dentist-card')
  end

  it 'marks a Russian article on the Kazakh page instead of hiding it' do
    article('Пульпит')

    get '/kk/journal'

    expect(response.body).to include('Пульпит', I18n.t('journal.in_russian', locale: :kk))
  end

  it 'puts articles in the sitemap, and gives a fact no page', :indexing do
    article('Кариес: что это')
    fact = Post.create!(kind: :fact, title: 'Эмаль — самая твёрдая ткань', status: :published, reviewed_by_dentist: reviewer)

    get '/sitemap.xml'
    expect(response.body).to include("/journal/#{Slug.call('Кариес: что это')}")

    get "/journal/#{fact.slug}"
    expect(response).to have_http_status(:not_found)
  end

  describe 'covers' do
    it 'draws an illustration for an article without a cover' do
      article('Кариес: что это')

      get '/journal'

      card = response.parsed_body.at_css('#journal-articles ~ ul li')
      expect(card.at_css('svg[aria-hidden="true"]')).to be_present
      expect(card.at_css('img')).to be_nil
    end

    it 'shows the uploaded cover, resized, on the card and on the page' do
      post = article('Кариес: что это')
      post.cover.attach(io: StringIO.new(jpeg_with_exif), filename: 'cover.jpg', content_type: 'image/jpeg')

      get '/journal'
      expect(response.parsed_body.at_css('#journal-articles ~ ul li img')['src']).to include('/rails/active_storage/representations/')

      get "/journal/#{post.slug}"
      expect(response.parsed_body.at_css('article img')['src']).to include('/rails/active_storage/representations/')
    end

    it 'refuses a cover that is not a picture' do
      post = article('Кариес: что это')
      post.cover.attach(io: StringIO.new('%PDF-1.4'), filename: 'cover.pdf', content_type: 'application/pdf')

      expect(post).not_to be_valid
      expect(post.errors.details[:cover]).to include(error: :invalid_type)
    end
  end

  it 'gathers the facts into one numbered block' do
    3.times { |index| Post.create!(kind: :fact, title: "Факт #{index}", status: :published, reviewed_by_dentist: reviewer) }

    get '/journal'

    blocks = response.parsed_body.css('section[aria-labelledby="journal-facts"]')
    expect(blocks.size).to eq(1)
    expect(blocks.first.css('ol li').size).to eq(3)
  end
end
