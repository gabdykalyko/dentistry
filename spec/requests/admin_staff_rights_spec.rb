# frozen_string_literal: true

require 'rails_helper'

# The panel lets in moderators and admins alike, so what only an admin may do
# is enforced on the fields themselves: a moderator cannot make anyone (least
# of all themselves) an admin.
RSpec.describe 'Admin: what a moderator may not change', type: :request do
  let(:moderator) { User.create!(first_name: 'Модератор', role: :moderator, telegram_id: 760_001, password: 'x' * 32) }
  let(:admin) { User.create!(first_name: 'Админ', role: :admin, telegram_id: 760_002, password: 'x' * 32) }
  let(:patient) { User.create!(first_name: 'Пациент', telegram_id: 760_003, password: 'x' * 32) }

  it 'refuses a moderator changing anyone’s role, their own included' do
    login_as(moderator)

    put "/admin/resources/users/#{moderator.id}", params: { user: { role: 'admin', first_name: 'Модератор' } }
    put "/admin/resources/users/#{patient.id}", params: { user: { role: 'moderator', first_name: 'Пациентка' } }

    expect(moderator.reload).to be_moderator
    expect(patient.reload).to have_attributes(role: 'user', first_name: 'Пациентка')
  end

  it 'lets an admin change a role' do
    login_as(admin)

    put "/admin/resources/users/#{patient.id}", params: { user: { role: 'moderator' } }

    expect(patient.reload).to be_moderator
  end
end
