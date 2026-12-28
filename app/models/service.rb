# frozen_string_literal: true

class Service < ApplicationRecord
  include Sluggable

  sluggable_from :name

  # What the procedure page tells a patient before the list of dentists. Each
  # part is written in Russian and Kazakh; a Kazakh page falls back to the
  # Russian text until the Kazakh one is filled in.
  GUIDE_PARTS = %i[about stages duration visits faq].freeze
  GUIDE_MAX_LENGTH = 5000
  Guide = Data.define(:about, :stages, :duration, :visits, :faq) do
    def present? = to_h.values.any?(&:present?)
  end
  FaqItem = Data.define(:question, :answer)

  # Who does a procedure, by the service's category: speciality slugs. A clinic
  # having a price does not make its orthodontist an implant surgeon. A
  # category that is not listed is not narrowed. Medical call: owner to confirm.
  PERFORMERS = {
    'Терапия' => %w[terapevt endodontist detskiy-stomatolog],
    'Эндодонтия' => %w[terapevt endodontist detskiy-stomatolog],
    'Хирургия' => %w[hirurg implantolog],
    'Имплантология' => %w[implantolog hirurg],
    'Ортодонтия' => %w[ortodont],
    'Ортопедия' => %w[ortoped],
    'Пародонтология' => %w[parodontolog],
    'Гигиена' => %w[parodontolog terapevt detskiy-stomatolog],
    'Эстетика' => %w[terapevt ortoped],
    'Детская стоматология' => %w[detskiy-stomatolog]
  }.freeze

  def performers = PERFORMERS[category]

  # Whether a dentist with these speciality slugs does this procedure.
  def performed_by?(slugs) = performers.nil? || performers.intersect?(slugs)

  has_many :service_variants, dependent: :destroy
  has_many :clinic_services, dependent: :destroy
  has_many :dentist_cases, dependent: :nullify

  validates :name, presence: true, uniqueness: true
  validates :category, presence: true
  validates(*GUIDE_PARTS.flat_map { |part| %W[guide_#{part}_ru guide_#{part}_kk] }, length: { maximum: GUIDE_MAX_LENGTH })

  scope :by_category, ->(category) { where(category: category) }

  def guide(locale = I18n.locale)
    text = ->(part) { guide_text(part, locale) }

    Guide.new(about: text.call(:about), stages: lines(text.call(:stages)), duration: text.call(:duration),
              visits: text.call(:visits), faq: faq_items(text.call(:faq)))
  end

  def guide_reviewed? = guide_reviewed_at.present?

  private

  def guide_text(part, locale)
    own = self["guide_#{part}_#{locale}"] if %w[ru kk].include?(locale.to_s)
    own.presence || self["guide_#{part}_ru"].presence
  end

  def lines(text)
    text.to_s.lines.map { |line| line.strip.sub(/\A(?:\d+[.)]|[-•–])\s*/, '') }.compact_blank
  end

  # The panel takes the FAQ as plain text: a question on its own line, the
  # answer under it, a blank line before the next question.
  def faq_items(text)
    text.to_s.strip.split(/\r?\n\s*\r?\n/).filter_map do |block|
      question, *answer = block.lines.map(&:strip).compact_blank
      FaqItem.new(question:, answer: answer.join(' ')) if question && answer.any?
    end
  end
end
