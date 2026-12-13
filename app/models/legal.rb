# frozen_string_literal: true

# The legal documents the site publishes and the version people accept.
#
# The texts are in config/locales (terms:, consent:, privacy:, case_consent:)
# and are drafts until a lawyer has read them (docs/deployment.md). VERSION
# is the date they last changed in substance: bump it when they do, and every
# acceptance recorded from then on refers to the new text, while the old ones
# still say what was agreed to.
module Legal
  VERSION = '2026-12-14'
end
