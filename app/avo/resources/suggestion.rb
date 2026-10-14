# frozen_string_literal: true

class Avo::Resources::Suggestion < Avo::BaseResource
  self.title = -> { [record.dentist_name, record.clinic_name].compact_blank.join(' · ') }
  self.icon = 'tabler/outline/user-plus'

  def fields
    field :dentist_name, as: :text
    field :clinic_name, as: :text
    field :contact, as: :text
    field :status, as: :select, options: Avo::Labels.options(:suggestion, :status), sortable: true
    field :created_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true, only_on: %i[index show]
    field :city, as: :text, hide_on: :index
    field :comment, as: :textarea, hide_on: :index
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :suggestion }
  end
end
