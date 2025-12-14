# frozen_string_literal: true

source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby "3.2.8"

# === Gems in alphabetical order ===
# After adding a gem, run sort the gems in alphabetical order:
# gem exec ordinare

gem 'bootsnap', '>= 1.16.0', require: false # Reduces boot times through caching; required in config/boot.rb
gem 'devise', '~> 4.9'
gem 'dotenv-rails'
gem 'dry-initializer', '~> 3.2.0'
gem 'dry-monads', '~> 1.8.1'
gem 'dry-struct', '~> 1.8.0'
gem 'dry-validation', '1.11.1'
gem 'graphiql-rails'
gem 'graphql', '~> 2.5.13'
gem 'pg', '>= 0.18', '< 2.0'
gem 'puma', '6.6.0'
gem 'rails', '~> 7.2'
gem 'vite_rails', '~> 3.0'
gem 'factory_bot_rails', '~> 6.2' # We need it outside of test env for seeds

group :development, :test do
  gem 'pry-byebug', '~> 3.10'
  gem 'pry-rails', '~> 0.3.9'
  gem 'rspec-rails', '~> 6.1'
  gem 'rubocop', '~> 1.75.1', require: false
  gem 'rubocop-rails', '~> 2.31.0', require: false
  gem 'rubocop-rspec', '~> 3.5.0', require: false
end

group :development do
  gem "web-console"
end

group :test do
  gem 'shoulda-matchers', '~> 6.2.0'
end
gem "graphiql-rails", group: :development
