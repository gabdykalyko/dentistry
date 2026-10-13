# frozen_string_literal: true

# A phone that receives push notifications for a user, by its Expo push token.
class PushDevice < ApplicationRecord
  TOKEN_FORMAT = /\AExpo(nent)?PushToken\[[^\]]+\]\z/

  belongs_to :user

  enum :platform, { ios: 'ios', android: 'android' }, validate: true

  validates :token, presence: true, uniqueness: true, format: { with: TOKEN_FORMAT }
  validates :locale, inclusion: { in: %w[ru kk] }
end
