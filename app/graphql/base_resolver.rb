# frozen_string_literal: true

class BaseResolver < GraphQL::Schema::Resolver
  argument_class Types::BaseArgument
  include GraphqlAuthentication
end
