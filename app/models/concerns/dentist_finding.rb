# frozen_string_literal: true

# What people type to find a dentist besides a name in order: a complaint
# («зуб болит», «тіс ауырады») or the surname first.
module DentistFinding
  extend ActiveSupport::Concern

  TOOTH_WORDS = %w[зуб зубы зуба болит болят боль зубная ноет тіс тісім тісі тістер ауырады ауырып ауыратын].freeze
  FILLERS = %w[у меня мой очень менің қатты].freeze

  # Part of a word, or (for a short query) its beginning.
  BY_PART = <<~SQL.squish
    users.first_name ILIKE :query
    OR users.last_name ILIKE :query
    OR concat_ws(' ', users.first_name, users.last_name) ILIKE :query
    OR concat_ws(' ', users.last_name, users.first_name) ILIKE :query
    OR specializations.name ILIKE :query
    OR clinics.name ILIKE :query
    OR dentist_profiles.id IN (:named) OR dentist_profiles.id IN (:doers)
  SQL
  BY_WORD = <<~SQL.squish
    users.first_name ~* :query
    OR users.last_name ~* :query
    OR concat_ws(' ', users.first_name, users.last_name) ~* :query
    OR concat_ws(' ', users.last_name, users.first_name) ~* :query
    OR specializations.name ~* :query
    OR clinics.name ~* :query
    OR dentist_profiles.id IN (:named) OR dentist_profiles.id IN (:doers)
  SQL

  included do
    # Every word begins the first or the last name, in whatever order.
    scope :named, lambda { |query|
      words = query.to_s.split.first(4)
      next none if words.empty?

      words.reduce(joins(:user)) do |scope, word|
        like = "#{sanitize_sql_like(word)}%"
        scope.where('users.first_name ILIKE :like OR users.last_name ILIKE :like', like:)
      end
    }

    scope :search, lambda { |query|
      next with_specialization_slug('terapevt') if complaint?(query)

      # A short query matches from the start of a word, as in Service.matching.
      text = query.to_s.strip
      short = text.present? && text.length < Service::KEYWORD_QUERY_MIN
      pattern = short ? "\\m#{Regexp.escape(text)}" : "%#{sanitize_sql_like(text)}%"

      # A procedure finds only those who do it, not everyone at a clinic with a
      # price for it.
      matching = Service.matching(query)

      named_ids = DentistProfile.unscoped.named(query).select(:id)

      left_joins(:user, :specializations, :clinics)
        .where(short ? BY_WORD : BY_PART,
               query: pattern, doers: offers(matching).select(:dentist_profile_id), named: named_ids)
        .distinct
    }
  end

  class_methods do
    # For a clinic looking for somebody to invite; nil until it searches.
    def to_invite(query, except:)
      return if query.blank?

      approved.named(query).where.not(id: except).includes(:user, :specializations).limit(10).to_a
    end

    def complaint?(query)
      words = query.to_s.downcase.scan(/[[:alpha:]]+/)
      words.intersect?(TOOTH_WORDS) && (words - TOOTH_WORDS - FILLERS).empty?
    end
  end
end
