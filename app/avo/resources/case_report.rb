# frozen_string_literal: true

class Avo::Resources::CaseReport < Avo::BaseResource
  self.title = -> { "#{Avo::Labels.labels(:case_report, :reason)[record.reason]} · #{record.dentist_case.title}" }
  self.icon = 'tabler/outline/flag'
  self.includes = [:dentist_case]

  def fields
    field :reason, as: :select, options: Avo::Labels.options(:case_report, :reason)
    field :dentist_case, as: :belongs_to
    field :status, as: :select, options: Avo::Labels.options(:case_report, :status), sortable: true
    field :created_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true, only_on: %i[index show]
    field :comment, as: :textarea, hide_on: :index
    field :reporter, as: :belongs_to, hide_on: :index
    field :resolved_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :resolved_by, as: :belongs_to, hide_on: :index
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :case_report }
  end

  def actions
    action Avo::Actions::ResolveReport
  end
end
