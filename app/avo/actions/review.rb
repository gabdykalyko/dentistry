# frozen_string_literal: true

# Approving and rejecting a submitted profile or clinic is the same operation on
# two models, so it lives in one place. This is the moderation flow that used to
# be a React page plus two resolvers and two mutations.
module Avo
  module Actions
    class Review < Avo::BaseAction
      self.name = 'Проверить'
      self.standalone = false

      def fields
        field :decision,
              as: :select,
              name: 'Решение',
              options: { 'approved' => 'Одобрить', 'rejected' => 'Отклонить' },
              include_blank: false
      end

      def handle(query:, fields:, current_user:, **_args)
        decision = fields[:decision]

        query.each do |record|
          record.update!(status: decision, reviewed_at: Time.current, reviewed_by: current_user)
        end

        succeed "Обновлено записей: #{query.count}"
      end
    end
  end
end
