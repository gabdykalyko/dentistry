# frozen_string_literal: true

module Types
  class MutationType < Types::BaseObject
    # Auth
    field :register_user, mutation: Auth::GQL::Users::RegisterMutation
    field :login_user, mutation: Auth::GQL::Users::LoginMutation
    field :logout_user, mutation: Auth::GQL::Users::LogoutMutation
  end
end
