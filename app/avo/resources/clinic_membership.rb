class Avo::Resources::ClinicMembership < Avo::BaseResource
  self.title = -> { "#{record.dentist_profile.user.full_name} @ #{record.clinic.name}" }
  # self.icon = "tabler/outline/users"
  # self.avatar = {
  #   source: :avatar
  # }
  # self.includes = []
  # self.attachments = []
  # self.search = {
  #   query: -> { query.ransack(id_eq: q, m: "or").result(distinct: false) }
  # }

  def fields
    field :id, as: :id
    # field :avatar, as: :avatar
    field :clinic_id, as: :text
    field :dentist_profile_id, as: :text
    field :clinic_branch_id, as: :text
    field :consultation_price, as: :number, name: 'Цена приёма, ₸'
    field :status, as: :select, enum: ::ClinicMembership.statuses
    field :confirmed_by_clinic_at, as: :date_time
    field :confirmed_by_dentist_at, as: :date_time
    field :clinic, as: :belongs_to
    field :dentist_profile, as: :belongs_to
    field :clinic_branch, as: :belongs_to
  end
end
