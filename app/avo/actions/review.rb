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

      def handle(query:, current_user:, fields: {}, **_args)
        query.each do |record|
          attributes = { status: decision, reviewed_at: Time.current, reviewed_by: current_user }
          attributes[:rejection_reason] = fields[:reason].presence if record.is_a?(::Clinic)
          record.update!(attributes)
        end

        succeed "#{self.class.done_message}: #{query.count}"
      end

      def self.done_message = 'Готово'
    end
  end
end
