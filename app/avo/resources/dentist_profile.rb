class Avo::Resources::DentistProfile < Avo::BaseResource
  self.title = -> { record.user.full_name }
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
    field :years_of_experience, as: :number
    field :bio, as: :textarea
    field :status, as: :select, enum: ::DentistProfile.statuses
    field :submitted_at, as: :date_time
    field :reviewed_at, as: :date_time
    field :certificates, as: :files
    field :documents_verified_at, as: :date_time, readonly: true
    field :documents_verified_by, as: :belongs_to, readonly: true
    field :user, as: :belongs_to
    field :reviewed_by, as: :belongs_to
    field :dentist_specializations, as: :has_many
    field :specializations, as: :has_many, through: :dentist_specializations
    field :clinic_memberships, as: :has_many
    field :clinics, as: :has_many, through: :clinic_memberships
    field :dentist_cases, as: :has_many
    field :appointments, as: :has_many
  end

  def actions
    action Avo::Actions::Review
    action Avo::Actions::VerifyDocuments
  end
end
