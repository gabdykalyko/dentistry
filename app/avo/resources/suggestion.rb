class Avo::Resources::Suggestion < Avo::BaseResource
  self.title = -> { [record.dentist_name, record.clinic_name].compact_blank.join(" · ") }
  self.icon = "tabler/outline/user-plus"

  def fields
    field :id, as: :id
    field :status, as: :select, enum: ::Suggestion.statuses
    field :dentist_name, as: :text
    field :clinic_name, as: :text
    field :city, as: :text
    field :contact, as: :text
    field :comment, as: :textarea
    field :created_at, as: :date_time
  end
end
