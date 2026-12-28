# frozen_string_literal: true

# Who is on a clinic's team changed: the other side hears it from the bot.
# `user` is the dentist or admin the news is about.
class TeamNoticeJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  # Told to the person themselves; every other event goes to the clinic.
  TO_PERSON = %w[accepted request_declined removed admin_removed].freeze
  TO_OWNERS = %w[admin_joined admin_left].freeze

  def perform(event, clinic, user)
    recipients(event, clinic, user).each do |recipient|
      Auth::Services::BotMessage.deliver(recipient) do |locale|
        I18n.t("notifications.team.#{event}",
               name: ERB::Util.h(user.full_name), clinic: ERB::Util.h(clinic.bare_name),
               url: Auth::Services::BotMessage.site_url(path(event, clinic), locale:), locale:)
      end
    end
  end

  private

  def recipients(event, clinic, user)
    return [user] if TO_PERSON.include?(event)
    return clinic.owners.to_a - [user] if TO_OWNERS.include?(event)

    clinic.admins.to_a - [user]
  end

  def path(event, clinic)
    return '/account/doctor' if TO_PERSON.include?(event) && event != 'admin_removed'

    "/account/clinics/#{clinic.id}"
  end
end
