# frozen_string_literal: true

module Avo
  module Actions
    class Approve < Review
      self.name = 'Одобрить'
      self.message = 'Одобрить и показать на сайте?'
      self.confirm_button_label = 'Одобрить'
      self.decision = :approved

      def self.done_message = 'Одобрено'
    end
  end
end
