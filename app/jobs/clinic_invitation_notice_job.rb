# frozen_string_literal: true

# Tells a doctor that a clinic has invited them to its team.
class ClinicInvitationNoticeJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  def perform(membership)
    return unless membership.pending_dentist?

    dentist = membership.dentist_profile.user
    Auth::Services::BotMessage.deliver(dentist) do |locale|
      I18n.t('notifications.dentist.invited', clinic: ERB::Util.h(membership.clinic.bare_name),
                                              url: Auth::Services::BotMessage.site_url('/account/doctor', locale:), locale:)
    end
  end
end
