# frozen_string_literal: true

# Moderation, in messages: the moderators hear that something waits in the
# queue, and whoever sent it in hears the decision.
class ModerationNoticeJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  KINDS = { 'Clinic' => 'clinic', 'DentistProfile' => 'dentist_profile', 'DentistCase' => 'dentist_case',
            'CaseReport' => 'case_report', 'ReviewReport' => 'review_report' }.freeze

  def perform(record, event)
    case event
    when 'queued' then tell_moderators(KINDS.fetch(record.class.name))
    when 'name_queued' then tell_moderators('name')
    when 'name_approved', 'name_rejected' then tell_about_name(record, event.delete_prefix('name_'))
    else tell_author(record)
    end
  end

  private

  def tell_about_name(profile, decision)
    Auth::Services::BotMessage.deliver(profile.user) do |locale|
      I18n.t("notifications.moderation.#{decision}.name", name: ERB::Util.h(profile.user.full_name),
                                                          url: Auth::Services::BotMessage.site_url('/account', locale:), locale:)
    end
  end

  def tell_moderators(kind)
    User.where(role: %w[admin moderator]).where.not(telegram_id: nil).find_each do |moderator|
      Auth::Services::BotMessage.deliver(moderator) do |locale|
        I18n.t("notifications.moderation.queued.#{kind}",
               url: Auth::Services::BotMessage.site_url('/admin'), locale:)
      end
    end
  end

  def tell_author(record)
    return unless record.approved? || record.rejected?

    kind = decided_kind(record)
    authors(record).each do |user|
      Auth::Services::BotMessage.deliver(user) do |locale|
        text = I18n.t("notifications.moderation.#{record.status}.#{kind}",
                      name: ERB::Util.h(subject_name(record)), url: author_url(record, locale), locale:)
        reason = record.rejected? && record.try(:rejection_reason)
        reason ? "#{text}\n#{I18n.t('notifications.moderation.reason', reason: ERB::Util.h(reason), locale:)}" : text
      end
    end
  end

  # An approved dentist is shown only once a clinic has them.
  def decided_kind(record)
    return 'dentist_profile_no_clinic' if record.is_a?(DentistProfile) && record.approved? && record.clinic_memberships.listed.none?

    KINDS.fetch(record.class.name)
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
    when Clinic then record.bare_name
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
