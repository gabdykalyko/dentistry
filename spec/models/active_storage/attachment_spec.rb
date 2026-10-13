# frozen_string_literal: true

require 'rails_helper'

# Every model has a UUID key. Active Storage's record_id was once an integer, so
# a UUID was cast to its leading digits and attachments of different records
# collided. This keeps it from coming back.
RSpec.describe ActiveStorage::Attachment do
  it 'keys attachments by UUID, like every model' do
    expect(described_class.columns_hash['record_id'].sql_type).to eq('uuid')
  end

  it 'gives each record its own file' do
    users = Array.new(5) do |index|
      User.create!(phone: "+7703000040#{index}", first_name: "U#{index}",
                   password: 'password123', password_confirmation: 'password123')
    end
    users.each_with_index do |user, index|
      user.avatar.attach(io: StringIO.new("avatar #{index}"), filename: "#{index}.txt", content_type: 'text/plain')
    end

    expect(users.map { |user| User.find(user.id).avatar.blob.download }).to eq(Array.new(5) { |index| "avatar #{index}" })
  end

  it 'stores resized copies, whose records attach their file the same way' do
    user = User.create!(phone: '+77030000410', first_name: 'V', password: 'password123', password_confirmation: 'password123')
    user.avatar.attach(io: StringIO.new(jpeg_with_exif), filename: 'a.jpg', content_type: 'image/jpeg')

    variant = user.avatar.variant(resize_to_limit: [16, 16]).processed

    expect(variant.image.blob.download).to start_with("\xFF\xD8".b)
  end
end
