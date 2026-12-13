# frozen_string_literal: true

namespace :staff do
  # Beta: nobody has a password, so the first admin is somebody who has signed
  # in with Telegram once and is then promoted here.
  desc 'Make a Telegram-signed-in person an admin: rake staff:make_admin TELEGRAM=username (or the numeric id)'
  task make_admin: :environment do
    who = ENV.fetch('TELEGRAM').delete_prefix('@')
    user = who.match?(/\A\d+\z/) ? User.find_by(telegram_id: who) : User.find_by(telegram_username: who)
    abort "nobody with Telegram #{who} has signed in yet: sign in on the site first" if user.nil?

    user.update!(role: :admin)
    puts "admin ready: #{user.full_name} (@#{user.telegram_username || user.telegram_id})"
  end
end
