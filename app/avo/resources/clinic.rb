# frozen_string_literal: true

class Avo::Resources::Clinic < Avo::BaseResource
  self.icon = 'tabler/outline/building-hospital'
  self.search = {
    query: -> { query.where('name ILIKE :q OR address ILIKE :q OR phone ILIKE :q', q: "%#{q}%") }
  }

  def fields
    field :name, as: :text, sortable: true
    field :status, as: :select, options: Avo::Labels.options(:clinic, :status), sortable: true
    field :address, as: :textarea, only_on: %i[show new edit]
    field 'Адрес', as: :text, only_on: :index do
      [record.address, record.district].compact_blank.join(', ')
    end
    field :phone, as: :text
    field :whatsapp, as: :text, hide_on: :index,
                     help: 'Номер WhatsApp в любом виде: 8 701 123 45 67 или +7 (701) 123-45-67. ' \
                           'Без номера кнопки «Написать в WhatsApp» нет.'
    field :rejection_reason, as: :textarea, only_on: %i[show]
    field :submitted_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true

    field :description, as: :textarea, hide_on: :index
    field :city, as: :text, hide_on: :index
    field :district, as: :text, hide_on: :index
    field :coordinates, as: :text, hide_on: :index,
                        help: 'Широта и долгота через запятую, например 43.238949, 76.945465. В 2ГИС: правый ' \
                              'клик по зданию → скопировать координаты. Без них клиника не участвует в «Рядом».'
    field :city_slug, as: :text, hide_on: :index,
                      help: 'Латиницей, как в адресе сайта: almaty для /dentists/almaty.'
    field :email, as: :text, hide_on: :index
    field :license_number, as: :text, hide_on: :index,
                           help: 'Номер и дата лицензии на медицинскую деятельность, как в документе: ' \
                                 '«№ 21012345 от 12.03.2021». Показывается на странице клиники.'
    field :logo, as: :file, is_image: true, hide_on: :index
    field :photos, as: :files, hide_on: :index
    field :reviewed_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', hide_on: :index
    field :reviewed_by, as: :belongs_to, hide_on: :index

    field :clinic_memberships, as: :has_many
    field :clinic_admins, as: :has_many
    field :clinic_services, as: :has_many
    field :clinic_branches, as: :has_many
    field :appointments, as: :has_many
  end

  def filters
    filter Avo::Filters::Status, arguments: { model: :clinic }
  end

  def actions
    action Avo::Actions::AddClinicStaff
    action Avo::Actions::Approve
    action Avo::Actions::Reject
  end
end
