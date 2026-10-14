# frozen_string_literal: true

module Avo
  module Actions
    class RestoreReview < Review
      self.name = 'Вернуть отзыв'
      self.message = 'Снова показать отзыв на сайте?'
      self.confirm_button_label = 'Вернуть'
      self.decision = :approved

      def self.done_message = 'Возвращено'
    end
  end
end
