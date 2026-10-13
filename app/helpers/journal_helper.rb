# frozen_string_literal: true

module JournalHelper
  # "Написать разработчику": a Telegram link from DEVELOPER_TELEGRAM_URL. Only a
  # t.me link is accepted, and without one the button is simply not shown.
  def developer_contact_url
    url = ENV.fetch('DEVELOPER_TELEGRAM_URL', nil)
    url if url.to_s.start_with?('https://t.me/')
  end

  # One fact for the home page, in the page's language when there is one.
  def fact_of_the_day
    facts = Post.live.fact
    facts.where(locale: I18n.locale).order(Arel.sql('RANDOM()')).first || facts.order(Arel.sql('RANDOM()')).first
  end
end
