# frozen_string_literal: true

module Types
  class BaseEnum < GraphQL::Schema::Enum
    class << self
      def values_from_hash(hash, key_as_value: false, upcase_key: true)
        hash.each do |k, v|
          value(upcase_key ? k.upcase : k, value: key_as_value ? k : v)
        end
      end

      def values_from_array(array, &block)
        array.each do |v|
          block ? value(block.call(v), value: v) : value(v)
        end
      end
    end
  end
end
