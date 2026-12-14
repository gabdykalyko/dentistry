# frozen_string_literal: true

class Avo::Resources::Post < Avo::BaseResource
  self.title = :title
  self.icon = 'tabler/outline/notebook'
  self.search = { query: -> { query.where('title ILIKE :q', q: "%#{q}%") } }
  # to_param is the slug, so Avo's own URLs carry it; see Service.
  self.find_record_method = lambda {
    id.is_a?(Array) ? query.where(slug: id) : query.find_by(slug: id) || query.find(id)
  }

  def fields
    field :title, as: :text
    field :kind, as: :select, options: Avo::Labels.options(:post, :kind)
    field :status, as: :select, options: Avo::Labels.options(:post, :status),
                   help: 'Статьи и факты публикуются только после проверки врачом: укажите его ниже.'
    field :locale, as: :select, options: { 'Русский' => 'ru', 'Қазақша' => 'kk' }
    field :published_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true
    field :slug, as: :text, hide_on: :index, help: 'Адрес. Задаётся при создании и потом не меняется.'
    field :summary, as: :textarea, hide_on: :index
    field :cover, as: :file, is_image: true, hide_on: :index,
                  help: 'Обложка статьи: горизонтальная, от 1600 px в ширину, JPEG, PNG или WebP. ' \
                        'Без неё на карточке будет рисунок. Не фото пациентов.'
    field :body, as: :trix, hide_on: :index
    field :reviewed_by_dentist, as: :belongs_to, hide_on: :index
    field :specialization, as: :belongs_to, hide_on: :index,
                           help: 'Для статьи: врачи этой специальности появятся внизу.'
    field :service, as: :belongs_to, hide_on: :index, help: 'Или процедура.'
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :post }
  end
end
