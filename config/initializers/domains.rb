# frozen_string_literal: true

require Rails.root.join('app/domains/domain_helpers.rb')

Rails.application.reloader.to_prepare do
  DomainHelpers.get_domains.each do |domain|
    # Collapse models only (so User is User, not Auth::Models::User)
    models_path = Rails.root.join("app/domains/#{domain}/models")
    if Dir.exist?(models_path)
      Rails.autoloaders.main.collapse(models_path)

      unless Rails.application.config.eager_load
        Rails.autoloaders.main.eager_load_dir(models_path)
      end
    end

    # GQL is NOT collapsed - so Auth::GQL::Users::Type works correctly
    # Zeitwerk will find it from app/domains/auth/gql/users/type.rb
  end
end
