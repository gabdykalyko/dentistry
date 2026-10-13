# frozen_string_literal: true

# A dentist or clinic a visitor thinks belongs here. Staff work through them in
# Avo; nothing here is published.
class Suggestion < ApplicationRecord
  enum :status, { new: 'new', contacted: 'contacted', added: 'added', declined: 'declined' }, prefix: true

  validates :comment, length: { maximum: 2000 }
  validate :names_someone

  private

  def names_someone
    errors.add(:base, :names_someone) if dentist_name.blank? && clinic_name.blank?
  end
end
