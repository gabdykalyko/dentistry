# frozen_string_literal: true

module Avo
  module Actions
    # A moderation decision on whatever is selected: dentists, clinics, cases,
    # reviews. Each subclass is one button with one outcome, so the panel says
    # "Одобрить" and "Отклонить" instead of asking for a decision in a form.
    # Records who decided and when.
    class Review < Avo::BaseAction
      self.standalone = false
      class_attribute :decision

      def handle(query:, current_user:, **_args)
        query.each do |record|
          record.update!(status: decision, reviewed_at: Time.current, reviewed_by: current_user)
        end

        succeed "#{self.class.done_message}: #{query.count}"
      end

      def self.done_message = 'Готово'
    end
  end
end
