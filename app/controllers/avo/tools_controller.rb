# frozen_string_literal: true

# The panel's home page: everything that is waiting for a person, oldest first.
# Each queue says how many there are, shows the first few with a link straight
# to the record (where Одобрить / Отклонить live), and links to the whole list
# already filtered. Russian only, like the rest of the panel.
class Avo::ToolsController < Avo::ApplicationController
  SHOWN = 5

  # The booking funnel for the last week, each step split by site and app
  # (AnalyticsEvent). Counts, not people: the events carry no one.
  FUNNEL = [
    ['search', 'Нашли список врачей'],
    ['slot_opened', 'Открыли время записи'],
    ['code_sent', 'Получили код'],
    ['request_created', 'Отправили заявку'],
    ['request_answered', 'Клиника ответила'],
    ['whatsapp_opened', 'Написали в WhatsApp']
  ].freeze

  Queue = Data.define(:title, :hint, :scope, :label, :list_path, :item_path)

  def queue
    @page_title = 'Ждёт решения'
    add_breadcrumb title: @page_title
    @queues = queues.map { |queue| [queue, queue.scope.count, queue.scope.limit(SHOWN).to_a] }
    @funnel = funnel
  end

  private

  def queues
    [
      Queue.new(
        title: 'Врачи на проверке', hint: 'Профиль появится в поиске после одобрения.',
        scope: DentistProfile.pending.includes(:user).order(:submitted_at),
        label: ->(profile) { profile.user.full_name },
        list_path: avo.resources_dentist_profiles_path(encoded_filters: status_filter(:pending)),
        item_path: ->(profile) { avo.resources_dentist_profile_path(profile) }
      ),
      Queue.new(
        title: 'Врачи меняют имя', hint: 'На сайте пока прежнее. Примите или отклоните в действиях профиля.',
        scope: DentistProfile.joins(:user).where.not(users: { name_requested_at: nil }).includes(:user)
                             .order('users.name_requested_at'),
        label: ->(profile) { "#{profile.user.full_name} → #{profile.user.pending_full_name}" },
        list_path: avo.resources_dentist_profiles_path,
        item_path: ->(profile) { avo.resources_dentist_profile_path(profile) }
      ),
      Queue.new(
        title: 'Клиники на проверке', hint: 'Клиника появится на сайте после одобрения.',
        scope: Clinic.pending.order(:submitted_at),
        label: :name.to_proc,
        list_path: avo.resources_clinics_path(encoded_filters: status_filter(:pending)),
        item_path: ->(clinic) { avo.resources_clinic_path(clinic) }
      ),
      Queue.new(
        title: 'Работы на проверке', hint: 'Первые три работы врача проверяются вручную: фото, согласие, нет лица.',
        scope: DentistCase.pending.includes(dentist_profile: :user).order(:created_at),
        label: ->(item) { "#{item.title} — #{item.dentist_profile.user.full_name}" },
        list_path: avo.resources_dentist_cases_path(encoded_filters: status_filter(:pending)),
        item_path: ->(item) { avo.resources_dentist_case_path(item) }
      ),
      Queue.new(
        title: 'Жалобы на работы', hint: 'Жалобы о приватности уже скрыли работу с сайта; решите, вернуть ли её.',
        scope: CaseReport.where(status: :open).includes(:dentist_case).order(:created_at),
        label: ->(report) { "#{Avo::Labels.labels(:case_report, :reason)[report.reason]} — #{report.dentist_case.title}" },
        list_path: avo.resources_case_reports_path(encoded_filters: status_filter(:open)),
        item_path: ->(report) { avo.resources_case_report_path(report) }
      ),
      Queue.new(
        title: 'Жалобы на отзывы', hint: 'Отзыв остаётся на сайте, пока вы не скроете его (Скрыть на отзыве). Потом закройте жалобу.',
        scope: ReviewReport.where(status: :open).includes(review: :author).order(:created_at),
        label: ->(report) { "#{Avo::Labels.labels(:review_report, :reason)[report.reason]} — #{report.review.author.first_name}" },
        list_path: avo.resources_review_reports_path(encoded_filters: status_filter(:open)),
        item_path: ->(report) { avo.resources_review_report_path(report) }
      ),
      Queue.new(
        title: 'Предложения врачей', hint: 'Пациенты подсказали, кого добавить. Свяжитесь и отметьте статус.',
        scope: Suggestion.where(status: :new).order(:created_at),
        label: ->(item) { [item.dentist_name, item.clinic_name].compact_blank.join(' · ') },
        list_path: avo.resources_suggestions_path(encoded_filters: status_filter(:new)),
        item_path: ->(item) { avo.resources_suggestion_path(item) }
      ),
      Queue.new(
        title: 'Просят удалить аккаунт', hint: 'Врачи и админы клиник. Разберитесь с заявками и клиникой, потом удалите.',
        scope: User.where.not(deletion_requested_at: nil).order(:deletion_requested_at),
        label: :full_name.to_proc,
        list_path: avo.resources_users_path(sort_by: :deletion_requested_at, sort_direction: :desc),
        item_path: ->(user) { avo.resources_user_path(user) }
      ),
      Queue.new(
        title: 'Гиды процедур ждут проверки', hint: 'Тексты на странице процедуры. Прочитайте с врачом и поставьте дату проверки.',
        scope: Service.where(guide_reviewed_at: nil).where.not(guide_about_ru: [nil, '']).order(:name),
        label: :name.to_proc,
        list_path: avo.resources_services_path,
        item_path: ->(service) { avo.resources_service_path(service) }
      ),
      Queue.new(
        title: 'Записи без ответа больше суток', hint: 'Клиника не ответила пациенту. Стоит позвонить в клинику.',
        scope: Appointment.pending.where(created_at: ...1.day.ago).includes(:clinic).order(:created_at),
        label: ->(item) { "#{item.clinic.name}, #{I18n.l(item.requested_at, format: '%d.%m %H:%M')}" },
        list_path: avo.resources_appointments_path(encoded_filters: status_filter(:pending)),
        item_path: ->(item) { avo.resources_appointment_path(item) }
      )
    ]
  end

  def funnel
    counts = AnalyticsEvent.since(7.days.ago).group(:name, :source).count
    FUNNEL.map do |name, label|
      web = counts[[name, 'web']].to_i
      app = counts[[name, 'app']].to_i
      unsplit = counts[[name, nil]].to_i
      # A code is sent by the server, which cannot tell site from app: no split
      # rather than a misleading zero.
      unsplit.positive? ? [label, web + app + unsplit, nil, nil] : [label, web + app, web, app]
    end
  end

  def status_filter(value)
    Avo::Filters::BaseFilter.encode_filters('Avo::Filters::Status' => value.to_s)
  end
end
