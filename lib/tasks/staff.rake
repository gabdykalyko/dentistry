# frozen_string_literal: true

namespace :staff do
  desc 'Create or promote an admin: rake staff:create_admin PHONE=+77001234567 EMAIL=a@b.c PASSWORD=... FIRST_NAME=...'
  task create_admin: :environment do
    phone = ENV.fetch('PHONE')
    email = ENV.fetch('EMAIL')
    password = ENV.fetch('PASSWORD')
    first_name = ENV.fetch('FIRST_NAME', 'Admin')

    user = User.find_or_initialize_by(phone: User.normalize_phone_number(phone))
    user.assign_attributes(
      email:,
      first_name:,
      role: :admin,
      password:,
      password_confirmation: password
    )
    user.save!

    puts "admin ready: #{user.phone} (#{user.email}), role=#{user.role}"
  end
end
