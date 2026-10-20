# frozen_string_literal: true

module Avo
  module Actions
    # On a clinic's page: put an owner, an admin or a dentist on the site by
    # phone, after a call (Clinics::Services::StaffOnboarding). They then sign
    # in with a code to that phone. Schedules and prices are on the dentist's
    # membership ("Врачи в клиниках") once it exists.
    class AddClinicStaff < Avo::BaseAction
      self.name = 'Добавить сотрудника'
      self.message = 'Человек войдёт на сайт по коду на этот номер. Если номер уже есть, добавится только роль.'
      self.confirm_button_label = 'Добавить'
      self.standalone = false

      # Ids unlike the clinic's own attributes: Avo prefills an action field
      # from the record when the names match, and a "phone" field opened with
      # the clinic's number in it.
      def fields
        field :person_phone, as: :text, name: 'Телефон', placeholder: '+7 701 234 56 78', required: true
        field :person_first_name, as: :text, name: 'Имя', required: true
        field :person_last_name, as: :text, name: 'Фамилия'
        field :role, as: :select, name: 'Роль', include_blank: false,
                     options: { 'Врач' => 'dentist', 'Админ клиники (владелец, регистратор)' => 'admin',
                                'Админ и врач' => 'both' }
      end

      def handle(query:, fields:, current_user:, **_args)
        return error('Выберите одну клинику.') unless query.one?

        result = Clinics::Services::StaffOnboarding.new(
          clinic: query.first, phone: fields[:person_phone], first_name: fields[:person_first_name],
          last_name: fields[:person_last_name], role: fields[:role], by: current_user
        ).call
        succeed "Готово: #{result.user.full_name}, #{result.user.phone}. Вход — по коду на этот номер."
      rescue ActiveRecord::RecordInvalid => e
        error "Не получилось: #{e.record.errors.full_messages.to_sentence}"
      end
    end
  end
end
