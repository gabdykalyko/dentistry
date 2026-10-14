# frozen_string_literal: true

module Avo
  module Actions
    class HideReview < Review
      self.name = 'Скрыть отзыв'
      self.message = 'Скрыть отзыв с сайта? Его можно будет вернуть.'
      self.confirm_button_label = 'Скрыть'
      self.decision = :rejected

      def self.done_message = 'Скрыто'
    end
  end
end
