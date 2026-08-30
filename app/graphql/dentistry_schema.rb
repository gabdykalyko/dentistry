# frozen_string_literal: true

class DentistrySchema < GraphQL::Schema
  mutation(Types::MutationType)
  query(Types::QueryType)

  # For batch-loading (see https://graphql-ruby.org/dataloader/overview.html)
  use GraphQL::Dataloader

  # /graphql is a public endpoint: anyone can post any document to it, so the
  # cost of a query has to be bounded before it runs, not after. The numbers are
  # well above what this app's own documents need (across all 27 of them the
  # deepest is 5 and the most complex is 38) and well below what it takes to
  # hurt the database.
  max_depth(12)
  max_complexity(200)

  # Limit the size of incoming queries:
  max_query_string_tokens(5000)

  # Stop validating when it encounters this many errors:
  validate_max_errors(100)
end
