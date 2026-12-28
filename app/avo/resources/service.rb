# frozen_string_literal: true

class Avo::Resources::Service < Avo::BaseResource
  self.icon = 'tabler/outline/tool'
  # The model's to_param is its slug (Sluggable), so Avo's own URLs carry the
  # slug; without this the record is looked up by id and every save is a 404.
  self.find_record_method = lambda {
    id.is_a?(Array) ? query.where(slug: id) : query.find_by(slug: id) || query.find(id)
  }

  FAQ_HELP = 'Вопрос на отдельной строке, ответ под ним, пустая строка перед следующим вопросом.'

  def fields
    field :name, as: :text
    field :name_kk, as: :text, help: 'Название по-казахски. Пустое — показывается русское.'
    field :category, as: :text
    field :position, as: :number, help: 'Порядок внутри категории.'
    field :keywords, as: :textarea, hide_on: :index, help: 'Как пациенты это называют, через запятую. По этим словам находит поиск.'
    field :description, as: :textarea
    field :slug, as: :text
    # The guide on the procedure page. Kazakh falls back to Russian where it
    # is empty. Medical text: it is read by the owner and a dentist, and the
    # date below says when.
    field :guide_reviewed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm',
                              help: 'Поставьте дату, когда тексты гида прочитал врач. Пустое поле — тексты ждут проверки.'
    field :guide_about_ru, as: :textarea, hide_on: :index, help: 'Что это: один-два абзаца, между ними пустая строка.'
    field :guide_about_kk, as: :textarea, hide_on: :index
    field :guide_stages_ru, as: :textarea, hide_on: :index, help: 'Этапы: по строке на этап.'
    field :guide_stages_kk, as: :textarea, hide_on: :index
    field :guide_duration_ru, as: :text, hide_on: :index, help: 'Например: 30–60 минут на один зуб.'
    field :guide_duration_kk, as: :text, hide_on: :index
    field :guide_visits_ru, as: :text, hide_on: :index, help: 'Например: обычно 1 визит.'
    field :guide_visits_kk, as: :text, hide_on: :index
    field :guide_faq_ru, as: :textarea, hide_on: :index, help: FAQ_HELP
    field :guide_faq_kk, as: :textarea, hide_on: :index
    field :service_variants, as: :has_many
    field :clinic_services, as: :has_many
  end
end
