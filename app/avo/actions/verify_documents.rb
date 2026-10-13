# frozen_string_literal: true

# "Документы проверены" on a dentist's profile: set once a moderator has seen
# the diploma and the specialist certificate, and taken off again if one turns
# out to be wrong. Who and when are kept.
module Avo
  module Actions
    class VerifyDocuments < Avo::BaseAction
      self.name = 'Документы проверены'
      self.standalone = false

      def fields
        field :decision,
              as: :select,
              name: 'Решение',
              options: { 'verify' => 'Диплом и сертификат проверены', 'revoke' => 'Снять отметку' },
              include_blank: false
      end

      def handle(query:, fields:, current_user:, **_args)
        verified = fields[:decision] == 'verify'

        query.each do |profile|
          profile.update!(documents_verified_at: (Time.current if verified),
                          documents_verified_by: (current_user if verified))
        end

        succeed "Обновлено профилей: #{query.count}"
      end
    end
  end
end
