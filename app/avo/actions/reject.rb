# frozen_string_literal: true

module Avo
  module Actions
    class Reject < Review
      self.name = 'Отклонить'
      self.message = 'Отклонить? На сайте это не появится.'
      self.confirm_button_label = 'Отклонить'
      self.decision = :rejected

      def fields
        field :reason, as: :textarea, name: 'Причина', help: 'Клиника увидит этот текст в кабинете и в боте.'
      end

      def self.done_message = 'Отклонено'
    end
  end
end
