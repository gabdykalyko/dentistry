# frozen_string_literal: true

# Closing a report once what it is about has been dealt with: a case approved
# back onto the site or rejected, a review hidden (Скрыть) or left up.
module Avo
  module Actions
    class ResolveReport < Avo::BaseAction
      self.name = 'Закрыть жалобу'
      self.standalone = false

      def handle(query:, current_user:, **_args)
        query.each { |report| report.update!(status: :resolved, resolved_at: Time.current, resolved_by: current_user) }

        succeed "Закрыто жалоб: #{query.count}"
      end
    end
  end
end
