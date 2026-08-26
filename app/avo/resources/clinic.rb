class Avo::Resources::Clinic < Avo::BaseResource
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
    field :name, as: :text
    field :description, as: :textarea
    field :address, as: :textarea
    field :city, as: :text
    field :district, as: :text
    field :phone, as: :text
    field :email, as: :text
    field :status, as: :select, enum: ::Clinic.statuses
    field :submitted_at, as: :date_time
    field :reviewed_at, as: :date_time
    field :city_slug, as: :text
    field :logo, as: :file
    field :photos, as: :files
    field :reviewed_by, as: :belongs_to
    field :clinic_admins, as: :has_many
    field :admins, as: :has_many, through: :clinic_admins
    field :clinic_branches, as: :has_many
    field :clinic_memberships, as: :has_many
    field :dentist_profiles, as: :has_many, through: :clinic_memberships
    field :clinic_services, as: :has_many
    field :services, as: :has_many, through: :clinic_services
    field :appointments, as: :has_many
  end

  def actions
    action Avo::Actions::Review
  end
end
