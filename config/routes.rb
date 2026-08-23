# frozen_string_literal: true

Rails.application.routes.draw do
  mount GraphiQL::Rails::Engine, at: '/graphiql', graphql_path: '/graphql' if Rails.env.development?
  post '/graphql', to: 'graphql#execute'
  devise_for :users

  get 'up' => 'rails/health#show', as: :rails_health_check
  get 'admin/moderation' => 'pages#home'
  get 'account' => 'pages#home'
  get 'dentists' => 'pages#home'
  get 'dentists/:id' => 'pages#home'
  get 'clinics' => 'pages#home'
  get 'clinics/:id' => 'pages#home'
  get 'procedures' => 'pages#home'

  root 'pages#home'
end
