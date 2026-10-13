# frozen_string_literal: true

# Closing a case report once the case itself has been dealt with: approved
# back onto the site with the Review action on the case, or rejected.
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
