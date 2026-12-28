# frozen_string_literal: true

class Avo::Resources::DentistProfile < Avo::BaseResource
  self.title = -> { record.user.full_name }
  self.icon = 'tabler/outline/stethoscope'
  self.includes = %i[user specializations]
  self.search = {
    query: lambda {
      query.joins(:user).where("users.first_name ILIKE :q OR users.last_name ILIKE :q OR users.phone ILIKE :q
                                OR CONCAT(users.first_name, ' ', users.last_name) ILIKE :q", q: "%#{q}%")
    }
  }

  def fields
    field 'Врач', as: :text, only_on: :index do
      record.user.full_name
    end
    field 'Специальности', as: :text, only_on: :index do
      record.specializations.map(&:name).join(', ')
    end
    field 'Просит сменить имя на', as: :text, only_on: :show, visible: -> { resource.record&.user&.name_requested_at.present? } do
      record.user.pending_full_name
    end
    field :status, as: :select, options: Avo::Labels.options(:dentist_profile, :status), sortable: true
    field :documents_verified_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', readonly: true, sortable: true
    field :submitted_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true

    # Moving a profile, with its patients' requests, to another account is an
    # admin's decision only.
    field :user, as: :belongs_to, hide_on: :index, disabled: -> { !current_user&.admin? }
    field :years_of_experience, as: :number, hide_on: :index
    field :bio, as: :textarea, hide_on: :index
    field :education, as: :textarea, hide_on: :index,
                      help: 'По строке на пункт: «КазНМУ им. Асфендиярова, стоматология, 2012».'
    field :qualifications, as: :textarea, hide_on: :index,
                           help: 'Сертификаты и курсы, по строке на пункт.'
    field :languages, as: :tags, hide_on: :index, suggestions: DentistProfile::LANGUAGES, enforce_suggestions: true,
                      help: 'Языки приёма: ru, kk, en.'
    field :accepts_children, as: :boolean, hide_on: :index
    field :whatsapp, as: :text, hide_on: :index,
                     help: 'Свой WhatsApp врача, если он сам отвечает пациентам. Иначе кнопка ведёт в WhatsApp клиники.'
    # Cleaned and cropped on assignment (DentistProfile#photo=), like any upload.
    field :photo, as: :file, is_image: true, hide_on: :index
    field :certificates, as: :files, hide_on: :index
    field :documents_verified_by, as: :belongs_to, readonly: true, hide_on: :index
    field :reviewed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :reviewed_by, as: :belongs_to, hide_on: :index

    field :specializations, as: :has_many, through: :dentist_specializations
    field :clinic_memberships, as: :has_many
    field :dentist_cases, as: :has_many
    field :appointments, as: :has_many
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :dentist_profile }
  end

  def actions
    action Avo::Actions::Approve
    action Avo::Actions::Reject
    action Avo::Actions::VerifyDocuments
    action Avo::Actions::ApproveName
    action Avo::Actions::RejectName
  end
end
