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

  # The order categories are listed in, with the key of each one's name in the
  # locale files. A category typed in the panel comes after, under its own name.
  CATEGORIES = {
    'Диагностика' => 'diagnostics', 'Терапия' => 'therapy', 'Эндодонтия' => 'endodontics',
    'Гигиена' => 'hygiene', 'Эстетика' => 'aesthetics', 'Хирургия' => 'surgery',
    'Имплантология' => 'implantology', 'Ортопедия' => 'prosthetics', 'Ортодонтия' => 'orthodontics',
    'Пародонтология' => 'periodontology', 'Детская стоматология' => 'children', 'Гнатология' => 'gnathology'
  }.freeze

  # Keywords count from the start of a word, and only for a query long enough
  # to mean something: two letters of a name would otherwise match them all.
  KEYWORD_QUERY_MIN = 4

  # What is ticked in advance for a new doctor, by the service's category:
  # speciality slugs. Only a suggestion: the doctor says what they do
  # (ProcedureChoice). A category that is not listed is suggested to everyone.
  SUGGESTED_FOR = {
    'Терапия' => %w[terapevt endodontist detskiy-stomatolog],
    'Эндодонтия' => %w[terapevt endodontist detskiy-stomatolog],
    'Гнатология' => %w[gnatolog],
    'Хирургия' => %w[hirurg implantolog],
    'Имплантология' => %w[implantolog],
    'Ортодонтия' => %w[ortodont],
    'Ортопедия' => %w[ortoped],
    'Пародонтология' => %w[parodontolog],
    'Гигиена' => %w[parodontolog terapevt detskiy-stomatolog],
    'Эстетика' => %w[terapevt ortoped],
    'Детская стоматология' => %w[detskiy-stomatolog]
  }.freeze

  CONSULTATION = 'konsultaciya-i-osmotr'
  SEDATION = 'lechenie-vo-sne-sedaciya'

  # X-rays and CT: a clinic's service rather than a dentist's. Nobody has them
  # ticked in advance, and their page lists clinics.
  def clinic_only? = category == 'Диагностика' && slug != CONSULTATION

  # Whether it is ticked in advance for a dentist with these speciality slugs.
  # Sedation is something a dentist offers on purpose, so never.
  def suggested_for?(slugs)
    return false if clinic_only? || slug == SEDATION

    !SUGGESTED_FOR.key?(category) || SUGGESTED_FOR[category].intersect?(slugs)
  end

  # A new procedure, or one moved to another category, reaches the doctors who
  # have not answered yet.
  after_save :suggest_to_unconfirmed, if: :saved_change_to_category?

  has_many :service_variants, dependent: :destroy
  has_many :clinic_services, dependent: :destroy
  has_many :dentist_services, dependent: :delete_all
  has_many :dentist_cases, dependent: :nullify
  has_many :visit_lengths, dependent: :delete_all
  has_many :appointments, dependent: :nullify

  validates :name, presence: true, uniqueness: true
  validates :category, presence: true
  validates(*GUIDE_PARTS.flat_map { |part| %W[guide_#{part}_ru guide_#{part}_kk] }, length: { maximum: GUIDE_MAX_LENGTH })

  scope :by_category, ->(category) { where(category: category) }
  scope :in_catalogue_order, -> { order(:position, :name) }

  # What a patient typed: the name in either language, the category, or an
  # everyday word («вырвать зуб»). A short query is a word or its beginning:
  # «кт» is the CT, not two letters inside «дефекта». «ё» and «е» are one letter.
  scope :matching, lambda { |query|
    text = query.to_s.strip.tr('ёЁ', 'еЕ')
    columns = %w[name name_kk category].map { |column| "translate(services.#{column}, 'ёЁ', 'еЕ')" }
    if text.present? && text.length < KEYWORD_QUERY_MIN
      next where(columns.map { |column| "#{column} ~* :word" }.join(' OR '), word: "\\m#{Regexp.escape(text)}")
    end

    found = where(columns.map { |column| "#{column} ILIKE :like" }.join(' OR '), like: "%#{sanitize_sql_like(text)}%")
    next found if text.blank?

    found.or(where("translate(services.keywords, 'ёЁ', 'еЕ') ~* ?", "\\m#{Regexp.escape(text)}"))
  }

  # [[category, procedures]] as every list shows them.
  def self.grouped(scope = all)
    scope.in_catalogue_order.group_by(&:category)
         .sort_by { |category, _| [CATEGORIES.keys.index(category) || CATEGORIES.size, category] }
  end

  def self.category_title(category)
    key = CATEGORIES[category]
    key ? I18n.t("service_categories.#{key}") : category
  end

  def category_title = self.class.category_title(category)

  # The name in the reader's language; `name` stays the Russian one, the slug's.
  def title(locale = I18n.locale)
    (name_kk.presence if locale.to_s == 'kk') || name
  end

  def guide(locale = I18n.locale)
    text = ->(part) { guide_text(part, locale) }

    Guide.new(about: text.call(:about), stages: lines(text.call(:stages)), duration: text.call(:duration),
              visits: text.call(:visits), faq: faq_items(text.call(:faq)))
  end

  def guide_reviewed? = guide_reviewed_at.present?

  private

  def suggest_to_unconfirmed
    DentistProfile.where(procedures_confirmed_at: nil).find_each(&:suggest_procedures!)
  end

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
