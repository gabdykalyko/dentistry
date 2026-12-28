# frozen_string_literal: true

# What people type to find a dentist besides a name in order: a complaint
# («зуб болит», «тіс ауырады») or the surname first.
module DentistFinding
  extend ActiveSupport::Concern

  TOOTH_WORDS = %w[зуб зубы зуба болит болят боль зубная ноет тіс тісім тісі тістер ауырады ауырып ауыратын].freeze
  FILLERS = %w[у меня мой очень менің қатты].freeze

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
