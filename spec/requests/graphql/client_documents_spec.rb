# frozen_string_literal: true

require 'rails_helper'

# Every query and mutation the clients actually ship — the web islands'
# .graphql files and the app's documents.ts — checked against the schema and
# the cost limits on DentistrySchema. Codegen catches a field that no longer
# exists, but only on the client's side and only when someone runs it; the
# depth and complexity limits are enforced nowhere but in production, where a
# document that trips one fails for every user at once.
module ClientDocuments
  module_function

  def web
    Rails.root.glob('app/javascript/shared/api/*.graphql').map { |path| [path.basename.to_s, path.read] }
  end

  # The app keeps its documents as tagged template strings, one operation each.
  def app
    Rails.root.join('mobile/src/api/documents.ts').read
         .scan(%r{/\* GraphQL \*/ `(.*?)`}m).flatten
         .map { |source| ['mobile/src/api/documents.ts', source] }
  end

  def operations
    (web + app).flat_map do |file, source|
      document = GraphQL.parse(source)
      document.definitions.grep(GraphQL::Language::Nodes::OperationDefinition).map do |operation|
        [file, operation.name, document]
      end
    end
  end
end

RSpec.describe 'Client GraphQL documents' do
  it 'finds the documents' do
    expect(ClientDocuments.web.size).to be >= 2
    expect(ClientDocuments.app.size).to be >= 20
  end

  ClientDocuments.operations.each do |file, name, document|
    it "#{name} (#{file}) is valid and within the limits" do
      query = GraphQL::Query.new(DentistrySchema, document:, operation_name: name)
      complexity, depth = GraphQL::Analysis.analyze_query(
        query, [GraphQL::Analysis::QueryComplexity, GraphQL::Analysis::QueryDepth]
      )

      expect(DentistrySchema.validate(document).map(&:message)).to be_empty
      expect(complexity).to be <= DentistrySchema.max_complexity
      expect(depth).to be <= DentistrySchema.max_depth
    end
  end
end
