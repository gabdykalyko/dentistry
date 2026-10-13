class Avo::Resources::CaseReport < Avo::BaseResource
  self.title = -> { "#{record.reason} · #{record.dentist_case.title}" }
  self.icon = "tabler/outline/flag"

  def fields
    field :id, as: :id
    field :status, as: :select, enum: ::CaseReport.statuses
    field :reason, as: :select, enum: ::CaseReport.reasons
    field :comment, as: :textarea
    field :dentist_case, as: :belongs_to
    field :reporter, as: :belongs_to
    field :created_at, as: :date_time
    field :resolved_at, as: :date_time
    field :resolved_by, as: :belongs_to
  end

  def actions
    action Avo::Actions::ResolveReport
  end
end
