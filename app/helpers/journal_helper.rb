# frozen_string_literal: true

module JournalHelper
  # "Написать разработчику": a Telegram link from DEVELOPER_TELEGRAM_URL. Only a
  # t.me link is accepted, and without one the button is simply not shown.
  def developer_contact_url
    url = ENV.fetch('DEVELOPER_TELEGRAM_URL', nil)
    url if url.to_s.start_with?('https://t.me/')
  end

  # The drawn cover's subject: a tooth unless the article is about something
  # with a better picture.
  COVER_MOTIFS = { 'implant' => :implant, 'detsk' => :child, 'ortodont' => :bite, 'parodont' => :gums,
                   'gigien' => :cleaning, 'protez' => :crown, 'ortoped' => :crown }.freeze
  COVER_PALETTES = [%w[text-sand text-clay], %w[text-pine-tint text-gold], %w[text-gold-tint text-clay]].freeze

  def journal_cover_motif(post)
    topic = [post.service&.slug, post.specialization&.slug].compact.join(' ')
    COVER_MOTIFS.find { |key, _motif| topic.include?(key) }&.last || :crown_tooth
  end

  # The ground and the small accent, picked by the post so neighbouring cards
  # differ but each article always gets the same one.
  def journal_cover_palette(post)
    COVER_PALETTES[Zlib.crc32(post.slug.to_s) % COVER_PALETTES.size]
  end

  # The cover as a share card and in the article's JSON-LD: 1200×630, the
  # size Open Graph asks for. Nil without an uploaded cover.
  def journal_cover_url(post)
    return unless post.cover.attached? && post.cover.blob.image?

    polymorphic_url(post.cover.variant(resize_to_fill: [1200, 630], saver: { strip: true, quality: 82 }))
  end

  # One fact for the home page, in the page's language when there is one.
  def fact_of_the_day
    facts = Post.live.fact
    facts.where(locale: I18n.locale).order(Arel.sql('RANDOM()')).first || facts.order(Arel.sql('RANDOM()')).first
  end
end
