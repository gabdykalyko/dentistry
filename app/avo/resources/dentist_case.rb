# frozen_string_literal: true

class Avo::Resources::DentistCase < Avo::BaseResource
  self.title = :title
  self.icon = 'tabler/outline/photo'
  self.includes = [:service, { dentist_profile: :user }]
  self.search = { query: -> { query.where('title ILIKE :q', q: "%#{q}%") } }

  def fields
    field :title, as: :text
    field 'Врач', as: :text, only_on: :index do
      record.dentist_profile.user.full_name
    end
    field 'Процедура', as: :text, only_on: :index do
      record.procedure_name
    end
    field :status, as: :select, options: Avo::Labels.options(:dentist_case, :status), sortable: true
    field :created_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true, only_on: %i[index show]

    field :dentist_profile, as: :belongs_to, hide_on: :index
    field :description, as: :textarea, hide_on: :index
    field :service, as: :belongs_to, hide_on: :index
    field :procedure_type, as: :text, hide_on: :index
    field :visits_count, as: :number, hide_on: :index
    field :price_from, as: :number, hide_on: :index
    field :price_to, as: :number, hide_on: :index
    field :completed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :consent_confirmed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :views_count, as: :number, hide_on: :index
    field :reviewed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :reviewed_by, as: :belongs_to, hide_on: :index

    field :photos, as: :has_many
    field :reports, as: :has_many
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :dentist_case }
  end

  def actions
    action Avo::Actions::Approve
    action Avo::Actions::Reject
  end
end
