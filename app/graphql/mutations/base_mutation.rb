# frozen_string_literal: true

module Mutations
  class BaseMutation < GraphQL::Schema::RelayClassicMutation
    argument_class Types::BaseArgument
    field_class Types::BaseField
    input_object_class Types::BaseInputObject
    object_class Types::BaseObject

    include GraphqlAuthentication

    private

    def mutation_error(code:, field: nil, message: nil, meta: nil)
      {
        code:,
        field:,
        message:,
        meta:
      }.compact
    end

    def validation_errors_for(errors, code_map: {})
      errors.map do |error|
        mutation_error(
          code: code_map.fetch([error.attribute, error.type], 'VALIDATION_ERROR'),
          field: error.attribute.to_s
        )
      end
    end
  end
end
