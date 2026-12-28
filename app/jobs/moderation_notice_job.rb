# frozen_string_literal: true

# Moderation, in messages: the moderators hear that something waits in the
# queue, and whoever sent it in hears the decision.
class ModerationNoticeJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  KINDS = { 'Clinic' => 'clinic', 'DentistProfile' => 'dentist_profile', 'DentistCase' => 'dentist_case',
            'CaseReport' => 'case_report', 'ReviewReport' => 'review_report' }.freeze

  def perform(record, event)
    event == 'queued' ? tell_moderators(record) : tell_author(record)
  end

  private

  def tell_moderators(record)
    kind = KINDS.fetch(record.class.name)
    User.where(role: %w[admin moderator]).where.not(telegram_id: nil).find_each do |moderator|
      Auth::Services::BotMessage.deliver(moderator) do |locale|
        I18n.t("notifications.moderation.queued.#{kind}",
               url: Auth::Services::BotMessage.site_url('/admin'), locale:)
      end
    end
  end

  def tell_author(record)
    return unless record.approved? || record.rejected?

    kind = KINDS.fetch(record.class.name)
    authors(record).each do |user|
      Auth::Services::BotMessage.deliver(user) do |locale|
        I18n.t("notifications.moderation.#{record.status}.#{kind}",
               name: ERB::Util.h(subject_name(record)), url: author_url(record, locale), locale:)
      end
    end
  end

  def authors(record)
    case record
    when Clinic then record.admins.to_a
    when DentistProfile then [record.user]
    when DentistCase then [record.dentist_profile.user]
    end
  end

  def subject_name(record)
    case record
    when Clinic then record.name
    when DentistCase then record.title
    else ''
    end
  end

  def author_url(record, locale)
    path = case record
           when Clinic then "/account/clinics/#{record.id}"
           when DentistProfile then '/account/doctor'
           else '/account/cases'
           end
    Auth::Services::BotMessage.site_url(path, locale:)
  end
end
