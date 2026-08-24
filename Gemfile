# frozen_string_literal: true

source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.3.11'

# === Gems in alphabetical order ===
# After adding a gem, run sort the gems in alphabetical order:
# gem exec ordinare

gem 'avo', '~> 4.1'
gem 'aws-sdk-s3', require: false # ActiveStorage on any S3-compatible bucket
gem 'bootsnap', '>= 1.16.0', require: false # Reduces boot times through caching; required in config/boot.rb
gem 'devise', '~> 5.0'
gem 'devise-jwt', '~> 0.13'
gem 'dotenv-rails'
gem 'factory_bot_rails', '~> 6.2'
gem 'graphql', '~> 2.6'
gem 'pg', '>= 0.18', '< 2.0'
gem 'propshaft' # Avo ships its own assets and needs a pipeline to serve them
gem 'puma', '~> 7.0'
gem 'rails', '~> 8.1'
gem 'vite_rails', '~> 3.11'

group :development, :test do
  gem 'pry-byebug', '~> 3.10'
  gem 'pry-rails', '~> 0.3.9'
  gem 'rspec-rails', '~> 8.0'
  gem 'rubocop', '~> 1.80', require: false
  gem 'rubocop-rails', '~> 2.34', require: false
  gem 'rubocop-rspec', '~> 3.7', require: false
end

group :development do
  gem 'graphiql-rails'
  gem 'web-console'
end

group :test do
  gem 'shoulda-matchers', '~> 6.5'
end
