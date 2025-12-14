# frozen_string_literal: true

namespace :graphql do
  desc 'Dump GraphQL schema'
  task schema_dump: :environment do
    schema_path = Rails.root.join('app/graphql/schema.graphql')
    File.write(schema_path, DentistrySchema.to_definition)
    puts "GraphQL schema dumped to #{schema_path}"
  end
end

