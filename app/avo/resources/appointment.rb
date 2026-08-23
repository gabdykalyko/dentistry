class Avo::Resources::Appointment < Avo::BaseResource
  self.title = -> { "#{record.patient&.full_name || record.guest_name} → #{record.clinic.name}" }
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
    field :patient_id, as: :text
    field :dentist_profile_id, as: :text
    field :clinic_id, as: :text
    field :clinic_branch_id, as: :text
    field :requested_at, as: :date_time
    field :comment, as: :textarea
    field :status, as: :select, enum: ::Appointment.statuses
    field :responded_at, as: :date_time
    field :scheduled_at, as: :date_time
    field :guest_name, as: :text
    field :guest_phone, as: :text
    field :patient, as: :belongs_to
    field :dentist_profile, as: :belongs_to
    field :clinic, as: :belongs_to
    field :clinic_branch, as: :belongs_to
  end
end
