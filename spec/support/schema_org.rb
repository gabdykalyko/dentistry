# frozen_string_literal: true

# An offline check of JSON-LD against the schema.org vocabulary: every node has
# a type we know, and every property belongs to one of its types (inheritance
# included). spec/fixtures/schema_org_properties.yml is generated from the
# published vocabulary for the types the site uses; a new type has to be added
# there first, which is the point.
module SchemaOrg
  PROPERTIES = YAML.load_file(Rails.root.join('spec/fixtures/schema_org_properties.yml')).transform_values(&:to_set)
  # Google's SearchAction annotation, part of the sitelinks search box format.
  ANNOTATIONS = %w[query-input].freeze

  module_function

  def unknown_properties(node, path = [])
    case node
    when Array then node.flat_map.with_index { |item, index| unknown_properties(item, path + [index]) }
    when Hash then node_problems(node, path)
    else []
    end
  end

  def node_problems(node, path)
    types = Array(node['@type'])
    return ["#{path.join('.')}: no @type"] if types.empty?

    unknown_types = types.reject { |type| PROPERTIES.key?(type) }
    return ["#{path.join('.')}: unknown type #{unknown_types.join(', ')}"] if unknown_types.any?

    node.reject { |key, _value| key.start_with?('@') }.flat_map do |key, value|
      own = known?(types, key) ? [] : ["#{(path + [key]).join('.')} is not a property of #{types.join('/')}"]
      own + unknown_properties(value, path + [key])
    end
  end

  def known?(types, key)
    ANNOTATIONS.include?(key) || types.any? { |type| PROPERTIES[type].include?(key) }
  end
end
