# frozen_string_literal: true

class Avo::Resources::User < Avo::BaseResource
  self.title = :full_name
  self.icon = 'tabler/outline/users'
  self.search = {
    query: lambda {
      query.where("first_name ILIKE :q OR last_name ILIKE :q OR phone ILIKE :q OR email ILIKE :q OR telegram_username ILIKE :q
                   OR CONCAT(first_name, ' ', last_name) ILIKE :q", q: "%#{q}%")
    }
  }

  def fields
    field 'Имя', as: :text, only_on: :index do
      record.full_name
    end
    # Kept current from Telegram on every sign-in (User#sync_telegram_username!);
    # invitations for a @username trust it, so only an admin may touch it.
    field :telegram_username, as: :text, name: 'Telegram', disabled: -> { !current_user&.admin? }
    field :phone, as: :text, hide_on: :index
    field :email, as: :text
    # Who is staff is the admins' call: a moderator who could set this could
    # make themselves an admin. A disabled field is not saved, whatever is posted.
    field :role, as: :select, options: Avo::Labels.options(:user, :role), disabled: -> { !current_user&.admin? }
    field :deletion_requested_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true,
                                  help: 'Врач или админ клиники попросил удалить аккаунт. Удалите вручную, ' \
                                        'разобравшись с заявками и клиникой.'
    field :created_at, as: :date_time, format: 'dd.LL.yyyy HH:mm', sortable: true, only_on: %i[index show]

    field :first_name, as: :text, hide_on: :index
    field :last_name, as: :text, hide_on: :index
    field :phone_verified, as: :boolean, hide_on: :index
    field :email_verified, as: :boolean, hide_on: :index
    field :avatar, as: :file, is_image: true, hide_on: :index

    field :dentist_profile, as: :has_one
    field :managed_clinics, as: :has_many, through: :clinic_admins
    field :appointments, as: :has_many
  end
end
