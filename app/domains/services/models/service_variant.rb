# frozen_string_literal: true

class ServiceVariant < ApplicationRecord
  belongs_to :service

  validates :name, presence: true, uniqueness: { scope: :service_id }

  default_scope { order(position: :asc) }
end
