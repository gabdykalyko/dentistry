# frozen_string_literal: true

module Auth
  module Services
    # Issues and revokes JWTs for API clients (the mobile app).
    #
    # devise-jwt normally dispatches tokens by matching request paths, which
    # does not work here: every operation goes through POST /graphql, so the
    # login mutation would not be distinguishable from any other. Tokens are
    # therefore issued and revoked explicitly from the auth mutations.
    module AccessTokens
      module_function

      # With `id` and `at` the token is the same every time it is asked for
      # (a repeated sign-in answer, TelegramLogin#repeatable?).
      def issue(user, id: nil, at: nil)
        payload = Warden::JWTAuth::PayloadUserHelper.payload_for_user(user, :user).merge('aud' => nil)
        if id
          payload.merge!('jti' => id, 'iat' => at.to_i,
                         'exp' => at.to_i + Warden::JWTAuth.config.expiration_time)
        end
        Warden::JWTAuth::TokenEncoder.new.call(payload)
      end

      # Returns true when the token was revoked, false when it was missing or
      # unusable — a client sending us a broken token is not an error worth
      # surfacing, it is already unauthenticated.
      def revoke(token, user)
        return false if token.blank?

        payload = Warden::JWTAuth::TokenDecoder.new.call(token)
        return false unless Warden::JWTAuth::PayloadUserHelper.scope_matches?(payload, :user)
        return false unless payload['sub'] == String(user.jwt_subject)

        JwtDenylist.revoke_jwt(payload, user)
        true
      rescue JWT::DecodeError
        false
      end

      # The user a request's token names, or nil: malformed, expired, revoked
      # (JwtDenylist) or for a user who is gone. Read from the token alone, so
      # a session cookie riding along with an API request never counts.
      def user_for(token)
        return nil if token.blank?

        Warden::JWTAuth::UserDecoder.new.call(token, :user, nil)
      rescue JWT::DecodeError
        nil
      end

      def from_authorization_header(header)
        return nil if header.blank?

        match = header.match(/\ABearer (?<token>.+)\z/)
        match && match[:token]
      end
    end
  end
end
