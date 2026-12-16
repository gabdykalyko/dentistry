# frozen_string_literal: true

module Avo
  module Actions
    # On a clinic's page: put an owner, an admin or a dentist on the site after
    # a call (Clinics::Services::StaffOnboarding). The answer is an invite link
    # to send them; opening it in Telegram makes them that person. Schedules and
    # prices are on the dentist's membership ("Врачи в клиниках") once it exists.
    class AddClinicStaff < Avo::BaseAction
      self.name = 'Добавить сотрудника'
      self.message = 'Получите ссылку-приглашение и отправьте её человеку: он откроет её в Telegram и войдёт.'
      self.confirm_button_label = 'Добавить'
      self.standalone = false

      # Ids unlike the clinic's own attributes: Avo prefills an action field
      # from the record when the names match.
      def fields
        field :person_first_name, as: :text, name: 'Имя', required: true
        field :person_last_name, as: :text, name: 'Фамилия'
        field :role, as: :select, name: 'Роль', include_blank: false,
                     options: { 'Врач' => 'dentist', 'Админ клиники (владелец, регистратор)' => 'admin',
                                'Админ и врач' => 'both' }
      end

      def handle(query:, fields:, current_user:, **_args)
        return error('Выберите одну клинику.') unless query.one?

        # Before anyone is made: without a bot there is no link to send, and a
        # person with a clinic's roles and an invite nobody can see would stay.
        bot = Auth::Services::TelegramBot.username
        return error('Бот Telegram не настроен: приглашение не отправить.') if bot.nil?

        result = Clinics::Services::StaffOnboarding.new(
          clinic: query.first, first_name: fields[:person_first_name],
          last_name: fields[:person_last_name], role: fields[:role], by: current_user
        ).call

        succeed "Готово: #{result.user.full_name}. Отправьте ссылку (действует 7 дней): " \
                "#{result.invite.deep_link(bot)}"
      rescue ActiveRecord::RecordInvalid => e
        error "Не получилось: #{e.record.errors.full_messages.to_sentence}"
      end
    end
  end
end
