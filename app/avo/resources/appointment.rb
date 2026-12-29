# frozen_string_literal: true

class Avo::Resources::Appointment < Avo::BaseResource
  self.title = -> { "#{record.patient&.full_name || record.guest_name} → #{record.clinic.name}" }
  self.icon = 'tabler/outline/calendar-event'
  self.includes = [:patient, :clinic, { dentist_profile: :user }]
  self.default_sort_column = :requested_at

  def fields
    field :requested_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true
    field 'Пациент', as: :text, only_on: :index do
      record.patient&.full_name || record.guest_name
    end
    field 'Врач', as: :text, only_on: :index do
      record.dentist_profile.user.full_name
    end
    field 'Клиника', as: :text, only_on: :index do
      record.clinic.name
    end
    field :status, as: :select, options: Avo::Labels.options(:appointment, :status), sortable: true

    field :patient, as: :belongs_to, hide_on: :index
    field :guest_name, as: :text, hide_on: :index
    field :guest_phone, as: :text, hide_on: :index
    field :dentist_profile, as: :belongs_to, hide_on: :index
    field :clinic, as: :belongs_to, hide_on: :index
    field :clinic_branch, as: :belongs_to, hide_on: :index
    field :service, as: :belongs_to, hide_on: :index
    field :duration_minutes, as: :number, hide_on: :index
    field :comment, as: :textarea, hide_on: :index
    field :responded_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :scheduled_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :appointment }
  end
end
