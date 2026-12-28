# frozen_string_literal: true

module Avo
  module Actions
    # A doctor's new name (Auth::Services::NameChange): put it on the site.
    class ApproveName < Avo::BaseAction
      self.name = 'Принять новое имя'
      self.message = 'Показать новое имя на сайте?'
      self.confirm_button_label = 'Принять'
      self.standalone = false

      def handle(query:, **_args)
        done = query.count { |profile| profile.user.decide_name!(approve: true) }
        succeed "Имя изменено: #{done}"
      end
    end
  end
end
