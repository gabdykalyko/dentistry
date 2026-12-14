# frozen_string_literal: true

# Run using bin/ci. GitHub Actions runs the same file, so a green bin/ci on your
# machine means a green CI, and an agent has one command to check its work.
#
# Needs a database for the specs: locally the development one, in CI the
# postgres service from .github/workflows/ci.yml.

CI.run do
  step 'Style: Ruby', 'bundle exec rubocop'
  step 'Style: design tokens', 'bin/check-design-tokens'
  # tokens.css and the app's tokens.ts are generated from design/tokens.json.
  step 'Style: generated tokens are current', 'node scripts/build-tokens.mjs --check'
  step 'Autoload: Zeitwerk', 'bundle exec rails zeitwerk:check'

  step 'Security: gem audit', 'bundle exec bundle-audit check --update'
  # Production dependencies only. The dev-only advisories sit under
  # graphql-codegen, and one of them (braces) has no fixed release to move to.
  step 'Security: npm audit', 'npm audit --omit=dev --audit-level=high'
  step 'Security: Brakeman', 'bundle exec brakeman --quiet --no-pager --exit-on-warn --exit-on-error'

  step 'Tests: RSpec', 'bundle exec rspec'
  step 'Types: TypeScript', 'npx tsc --noEmit'

  # The generated GraphQL types are committed. If regenerating them changes
  # anything, a document or the schema was edited without running codegen.
  step 'Types: GraphQL codegen is current',
       'npm run codegen && git diff --exit-code -- app/graphql/schema.graphql ' \
       'app/javascript/shared/api/generated/types.ts'

  # --force: vite_ruby skips a build whose sources did not change, and the
  # check below must read this build's output.
  step 'Build: production assets', 'env RAILS_ENV=production bundle exec vite build --force'
  # Vite leaves a url() it cannot resolve as it is, with only a warning: the
  # fonts shipped as 404s that way once.
  step 'Build: every url() in the CSS resolves', 'bin/check-built-assets'
end
