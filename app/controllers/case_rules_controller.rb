# frozen_string_literal: true

# The rules for publishing clinical cases. One page for both readers: the
# dentist about to upload, and the patient wondering whether the photos are
# real. The short list in the upload form is read from the same keys.
class CaseRulesController < ApplicationController
  def show
    @page = PageMetadata.build(
      heading: t('case_rules.heading'),
      description: t('case_rules.meta'),
      canonical: canonical_url
    )
  end
end
