# frozen_string_literal: true

require 'rails_helper'

# The name came from Telegram and could not be changed. A patient's changes at
# once; a doctor who is on the site waits for a moderator.
RSpec.describe 'Changing one’s name', type: :request do
  include ActiveJob::TestHelper

  let(:sent) { [] }
  let(:user) { User.create!(first_name: 'Маша 🌸', telegram_id: 672_001, password: 'password123') }
  let(:moderator) { User.create!(first_name: 'Мод', telegram_id: 672_009, role: :moderator, password: 'password123') }

  before do
    moderator
    allow(Auth::Services::TelegramBot).to receive(:configured?).and_return(true)
    allow(Auth::Services::TelegramBot).to receive(:send_message) { |chat_id:, text:, **| sent << [chat_id, text] }
    login_as(user)
  end

  def rename(first, last)
    perform_enqueued_jobs { patch '/account', params: { user: { first_name: first, last_name: last } } }
  end

  it 'changes a patient’s name at once' do
    rename(' Мария ', 'Ким')

    expect(response).to redirect_to('/account')
    expect(user.reload.full_name).to eq('Мария Ким')
  end

  it 'does not take an empty or endless name' do
    rename('', 'Ким')
    rename('а' * 51, '')

    expect(user.reload.full_name).to eq('Маша 🌸')
  end

  context 'with a doctor on the site' do
    let!(:profile) { DentistProfile.create!(user:, status: :approved) }

    it 'keeps the old name until a moderator accepts the new one', :aggregate_failures do
      rename('Мария', 'Ким')

      expect(user.reload).to have_attributes(full_name: 'Маша 🌸', pending_full_name: 'Мария Ким')
      expect(sent).to contain_exactly([672_009, a_string_including('смена имени')])
      get '/account'
      expect(response.body).to include('Новое имя «Мария Ким» ждёт проверки')

      login_as(moderator)
      get '/admin/queue'
      expect(response.body).to include('Врачи меняют имя', 'Маша 🌸 → Мария Ким')

      sent.clear
      perform_enqueued_jobs { user.decide_name!(approve: true) }
      expect(user.reload).to have_attributes(full_name: 'Мария Ким', pending_full_name: nil)
      expect(sent).to contain_exactly([672_001, a_string_including('Новое имя одобрено: Мария Ким')])
    end

    it 'keeps the old name when the moderator says no' do
      rename('Доктор', 'Лучший')
      perform_enqueued_jobs { user.reload.decide_name!(approve: false) }

      expect(user.reload).to have_attributes(full_name: 'Маша 🌸', pending_full_name: nil)
      expect(sent.last).to match([672_001, a_string_including('не одобрено')])
    end

    it 'decides from the panel’s actions' do
      rename('Мария', 'Ким')

      Avo::Actions::ApproveName.new.handle(query: [profile.reload])

      expect(user.reload.full_name).to eq('Мария Ким')
    end
  end
end
