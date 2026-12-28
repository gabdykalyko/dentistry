# frozen_string_literal: true

class ServiceVariant < ApplicationRecord
  # The only variant of a procedure priced in one way. Not printed.
  STANDARD = 'Стандарт'

  belongs_to :service

  validates :name, presence: true, uniqueness: { scope: :service_id }

  default_scope { order(position: :asc) }

  def standard? = name == STANDARD

  # What to print after the procedure's name; nil for a standard one.
  def label(locale = I18n.locale)
    title(locale) unless standard?
  end

  def title(locale = I18n.locale)
    (name_kk.presence if locale.to_s == 'kk') || name
  end
end
