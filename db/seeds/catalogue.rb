# frozen_string_literal: true

require_relative 'procedures'

# The reference lists every deployment has, production included: what a dentist
# can be and what a clinic can price. Read by db/seeds.rb and the demo fill
# (db/seeds/demo_data.rb). Creates only what is missing; the
# procedures themselves are in procedures.rb.
module CatalogueSeeds
  SPECIALIZATIONS = [
    { name: 'Терапевт', name_kk: 'Терапевт', category: 'Общая стоматология' },
    { name: 'Хирург', name_kk: 'Хирург', category: 'Хирургия' },
    { name: 'Ортодонт', name_kk: 'Ортодонт', category: 'Ортодонтия' },
    { name: 'Ортопед', name_kk: 'Ортопед', category: 'Ортопедия' },
    { name: 'Пародонтолог', name_kk: 'Пародонтолог', category: 'Пародонтология' },
    { name: 'Детский стоматолог', name_kk: 'Балалар стоматологы', category: 'Детская стоматология' },
    { name: 'Имплантолог', name_kk: 'Имплантолог', category: 'Имплантология' },
    { name: 'Гнатолог', name_kk: 'Гнатолог', category: 'Функциональная стоматология' },
    { name: 'Эндодонтист', name_kk: 'Эндодонтист', category: 'Терапия' }
  ].freeze

  module_function

  def specializations
    SPECIALIZATIONS.each_with_object({}) do |attributes, collection|
      collection[attributes[:name]] = Specialization.find_or_create_by!(name: attributes[:name]) do |specialization|
        specialization.category = attributes[:category]
      end
      fill(collection[attributes[:name]], name_kk: attributes[:name_kk])
    end
  end

  # Procedures are found by slug (their address), or by name for one added by
  # hand. What is already there keeps what was typed in the panel: only empty
  # fields are filled. Returns them by Russian name.
  def services
    ProcedureCatalogue::ENTRIES.each_with_index.to_h do |entry, index|
      service = procedure(entry)
      fill(service, name_kk: entry.name_kk, keywords: entry.keywords)
      fill(service, position: index + 1) if service.position.zero?
      variants(service, entry.variants)
      [entry.name, service]
    end
  end

  def procedure(entry)
    Service.find_by(slug: entry.slug) || Service.find_by(name: entry.name) ||
      Service.create!(slug: entry.slug, name: entry.name, category: entry.category)
  end

  def variants(service, list)
    list.each_with_index do |(name, name_kk), index|
      variant = ServiceVariant.find_or_create_by!(service:, name:) { |record| record.position = index + 1 }
      fill(variant, name_kk:)
    end
  end

  def fill(record, values)
    empty = values.reject { |attribute, _| attribute != :position && record[attribute].present? }
    record.update!(empty) if empty.any?
  end
end
