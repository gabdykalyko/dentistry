# frozen_string_literal: true

# A complaint about a review. The review stays up until a moderator hides it
# (Скрыть on the review); then the report is closed here.
class Avo::Resources::ReviewReport < Avo::BaseResource
  self.title = -> { "#{Avo::Labels.labels(:review_report, :reason)[record.reason]} · #{record.review.author.first_name}" }
  self.icon = 'tabler/outline/flag'
  self.includes = [{ review: :author }]

  def fields
    field :reason, as: :select, options: Avo::Labels.options(:review_report, :reason)
    field :review, as: :belongs_to
    field 'Текст отзыва', as: :textarea, only_on: :show do
      record.review.body
    end
    field :status, as: :select, options: Avo::Labels.options(:review_report, :status), sortable: true
    field :created_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true, only_on: %i[index show]
    field :comment, as: :textarea, hide_on: :index
    field :reporter, as: :belongs_to, hide_on: :index
    field :resolved_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :resolved_by, as: :belongs_to, hide_on: :index
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :review_report }
  end

  def actions
    action Avo::Actions::ResolveReport
  end
end
