# frozen_string_literal: true

module Avo
  module Actions
    # A doctor's new name (Auth::Services::NameChange): keep the old one.
    class RejectName < Avo::BaseAction
      self.name = 'Отклонить новое имя'
      self.message = 'Оставить прежнее имя?'
      self.confirm_button_label = 'Отклонить'
      self.standalone = false

      def handle(query:, **_args)
        done = query.count { |profile| profile.user.decide_name!(approve: false) }
        succeed "Отклонено: #{done}"
      end
    end
  end
end
