# frozen_string_literal: true

# The journal: articles on conditions and treatment, "Что нового" notes from
# the developer, and short facts. Server-rendered, because patients find it by
# searching for a symptom, and it ends where they can act: the dentists who
# treat what they just read about.
class JournalController < ApplicationController
  RELATED_DENTISTS = 3

  def index
    posts = Post.live.for_locale(I18n.locale)
                .includes(:specialization, :service, { cover_attachment: :blob }, reviewed_by_dentist: :user)
    @articles = posts.article
    @news = posts.news.limit(10)
    @facts = posts.fact.limit(6)

    @page = PageMetadata.build(heading: t('journal.index.heading'), description: t('journal.index.meta'), canonical: canonical_url)
  end

  def show
    @post = Post.live.where.not(kind: :fact).includes(reviewed_by_dentist: :user).find_by!(slug: params.expect(:slug))
    load_related_dentists

    @page = PageMetadata.build(heading: @post.title, description: @post.summary.presence || @post.title,
                               canonical: post_url, alternates: { @post.locale.to_sym => post_url },
                               image: helpers.journal_cover_url(@post), og_type: 'article')
  end

  private

  # A post is written in one language and lives at that language's address;
  # the same post under the other prefix points back here.
  def post_url
    journal_post_url(slug: @post.slug, locale: @post.locale == I18n.default_locale.to_s ? nil : @post.locale)
  end

  # "Кто это лечит в Алматы": the first cards of the matching list, the same
  # Listing the dentist pages use, so the free times are real.
  def load_related_dentists
    return unless @post.article? && (@post.specialization || @post.service)

    listing = Dentists::Services::Listing.new(city_slug: current_city_slug, sort: 'rating',
                                              specialization_slug: @post.specialization&.slug,
                                              service_slug: @post.service&.slug)
    @related = listing.cards.first(RELATED_DENTISTS)
    @board = listing.board
  end
end
