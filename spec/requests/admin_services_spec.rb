# frozen_string_literal: true

require 'rails_helper'

# The procedure guide and journal covers are edited in the panel. A service's,
# a specialization's and a post's address is its slug, so the panel has to find
# them by the slug its own forms post to.
RSpec.describe 'Admin: records addressed by slug', type: :request do
  let(:admin) do
    User.create!(phone: '+77030000601', email: 'services-admin@example.com', first_name: 'Админ', role: :admin,
                 password: 'password123', password_confirmation: 'password123')
  end
  let(:service) { Service.create!(name: 'Лечение кариеса', category: 'Терапия') }

  before { login_as(admin) }

  it 'opens a service by its slug and saves the guide' do
    get "/admin/resources/services/#{service.slug}/edit"
    expect(response).to have_http_status(:ok)

    put "/admin/resources/services/#{service.slug}",
        params: { service: { guide_about_ru: 'Кариес — разрушение эмали.', guide_duration_ru: '30–60 минут' } }

    expect(response).to redirect_to("/admin/resources/services/#{service.slug}")
    expect(service.reload.guide_about_ru).to eq('Кариес — разрушение эмали.')
    expect(service.guide_duration_ru).to eq('30–60 минут')
  end

  it 'opens a specialization by its slug' do
    specialization = Specialization.create!(name: 'Терапевт')

    get "/admin/resources/specializations/#{specialization.slug}/edit"

    expect(response).to have_http_status(:ok)
  end

  it 'saves a journal post by its slug' do
    post_record = Post.create!(kind: :news, title: 'Привет', summary: 'Коротко', body: 'Текст',
                               status: :published, published_at: 1.day.ago)

    put "/admin/resources/posts/#{post_record.slug}", params: { post: { title: 'Привет, StomDoc' } }

    expect(response).to redirect_to("/admin/resources/posts/#{post_record.slug}")
    expect(post_record.reload.title).to eq('Привет, StomDoc')
  end
end
