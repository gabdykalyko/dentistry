# frozen_string_literal: true

# Schema.org descriptions of pages rather than of a dentist or a clinic: the
# procedure guide, a journal article, the site itself and where a page sits.
# Rendered with `json_ld` from StructuredDataHelper.
module PageStructuredDataHelper
  # A procedure page: what the procedure is and how it goes, from the guide
  # dentists checked. Prices live in the description and the list, not here:
  # MedicalProcedure has no offers.
  def procedure_structured_data(service, guide:, url:, description:)
    {
      '@context' => 'https://schema.org',
      '@type' => 'MedicalProcedure',
      name: service.title,
      url:,
      description: guide&.about.presence || description,
      howPerformed: guide&.stages.presence&.join(' '),
      relevantSpecialty: StructuredDataHelper::DENTISTRY
    }
  end

  # A journal article or note. Medical articles name the dentist who checked
  # them on the page; here the publisher is the site.
  def article_structured_data(post, url:)
    {
      '@context' => 'https://schema.org',
      '@type' => 'Article',
      headline: post.title.truncate(110),
      description: post.summary.presence,
      image: journal_cover_url(post) || default_share_image_url,
      datePublished: post.published_at&.iso8601,
      dateModified: post.updated_at.iso8601,
      inLanguage: post.locale,
      mainEntityOfPage: url,
      author: organization_reference,
      publisher: organization_reference
    }
  end

  # The front page: the site itself, and how to search it.
  def website_structured_data(search_url_template)
    {
      '@context' => 'https://schema.org',
      '@type' => 'WebSite',
      name: PageMetadata::SITE_NAME,
      url: root_url,
      inLanguage: I18n.locale.to_s,
      publisher: organization_reference,
      potentialAction: {
        '@type' => 'SearchAction',
        target: { '@type' => 'EntryPoint', urlTemplate: search_url_template },
        'query-input' => 'required name=search_term_string'
      }
    }
  end

  # Where this page sits, so a search result can show the path instead of a bare
  # URL.
  # The procedure guide's questions, so a search engine can show them as such.
  def faq_structured_data(items)
    {
      '@context' => 'https://schema.org',
      '@type' => 'FAQPage',
      mainEntity: items.map do |item|
        { '@type' => 'Question', name: item.question, acceptedAnswer: { '@type' => 'Answer', text: item.answer } }
      end
    }
  end

  def breadcrumbs_structured_data(items)
    {
      '@context' => 'https://schema.org',
      '@type' => 'BreadcrumbList',
      itemListElement: items.each_with_index.map do |(name, url), index|
        { '@type' => 'ListItem', position: index + 1, name:, item: url }
      end
    }
  end

  private

  def organization_reference
    {
      '@type' => 'Organization',
      name: PageMetadata::SITE_NAME,
      url: root_url(locale: nil),
      logo: "#{request.base_url}/apple-touch-icon.png"
    }
  end
end
