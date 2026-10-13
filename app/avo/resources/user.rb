class Avo::Resources::User < Avo::BaseResource
  self.title = :full_name
  self.icon = "tabler/outline/users"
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
    field :phone, as: :text
    field :email, as: :text
    field :phone_verified, as: :boolean
    field :email_verified, as: :boolean
    field :first_name, as: :text
    field :last_name, as: :text
    field :deletion_requested_at, as: :date_time, help: "Врач или админ клиники попросил удалить аккаунт. Удалите вручную, разобравшись с заявками и клиникой."
    field :role, as: :select, enum: ::User.roles
    field :avatar, as: :file
    field :dentist_profile, as: :has_one
    field :clinic_admins, as: :has_many
    field :managed_clinics, as: :has_many, through: :clinic_admins
    field :appointments, as: :has_many
  end
end
