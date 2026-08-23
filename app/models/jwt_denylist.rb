# frozen_string_literal: true

# Revoked JWTs. A token is valid until its jti lands here or it expires.
class JwtDenylist < ApplicationRecord
  include Devise::JWT::RevocationStrategies::Denylist

  # Expired rows are dead weight; nothing reads them because the token itself
  # is already invalid by then.
  def self.purge_expired
    where(exp: ...Time.current).delete_all
  end
end
