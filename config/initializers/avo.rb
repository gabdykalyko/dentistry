# frozen_string_literal: true

Avo.configure do |config|
  config.root_path = '/admin'
  config.app_name = 'Dentistry'

  # Devise gives us current_user; only staff get past the door. Anyone else is
  # sent to the public site rather than shown a login form for a panel they
  # cannot use.
  config.current_user_method = :current_user
  config.authenticate_with do
    redirect_to main_app.root_path unless current_user&.moderator? || current_user&.admin?
  end

  config.click_row_to_view_record = true
end
