# frozen_string_literal: true

module GraphqlAuthentication
  private

  def current_user
    context[:current_user]
  end

  def authenticated?
    current_user.present?
  end

  def require_current_user!
    current_user || raise_unauthenticated_error
  end

  def sign_in_user!(user)
    context[:sign_in]&.call(user)
  end

  def sign_out_current_user!
    require_current_user!
    context[:sign_out]&.call
  end

  # Bearer token of the current request, when the caller is an API client.
  def access_token
    context[:access_token]
  end

  def request_ip
    context[:request_ip]
  end

  def require_moderator!
    user = require_current_user!
    return user if user.admin? || user.moderator?

    raise_forbidden_error
  end

  def raise_unauthenticated_error
    raise GraphQL::ExecutionError.new(
      'Authentication required',
      extensions: { code: 'UNAUTHENTICATED' }
    )
  end

  def raise_forbidden_error
    raise GraphQL::ExecutionError.new(
      'Forbidden',
      extensions: { code: 'FORBIDDEN' }
    )
  end
end
