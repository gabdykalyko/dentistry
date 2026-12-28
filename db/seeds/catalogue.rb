# frozen_string_literal: true

# The reference lists every deployment has, production included: what a dentist
# can be and what a clinic can price. Read by db/seeds.rb and the demo fill
# (db/seeds/demo_data.rb). Creates only what is missing.
module CatalogueSeeds
  SPECIALIZATIONS = [
    { name: 'Терапевт', category: 'Общая стоматология' },
    { name: 'Хирург', category: 'Хирургия' },
    { name: 'Ортодонт', category: 'Ортодонтия' },
    { name: 'Ортопед', category: 'Ортопедия' },
    { name: 'Пародонтолог', category: 'Пародонтология' },
    { name: 'Детский стоматолог', category: 'Детская стоматология' },
    { name: 'Имплантолог', category: 'Имплантология' },
    { name: 'Гнатолог', category: 'Функциональная стоматология' },
    { name: 'Эндодонтист', category: 'Терапия' }
  ].freeze

  SERVICES = [
    {
      name: 'Лечение кариеса',
      category: 'Терапия',
      description: 'Лечение кариозных поражений зубов',
      variants: [
        { name: 'Поверхностный', position: 1 },
        { name: 'Средний', position: 2 },
        { name: 'Глубокий', position: 3 }
      ]
    },
    {
      name: 'Лечение пульпита',
      category: 'Терапия',
      description: 'Эндодонтическое лечение воспаления пульпы',
      variants: [
        { name: 'Под микроскопом', position: 1 },
        { name: 'Эндомотором', position: 2 }
      ]
    },
    {
      name: 'Установка импланта',
      category: 'Имплантология',
      description: 'Установка зубного импланта',
      variants: [
        { name: 'Nobel Biocare', position: 1 },
        { name: 'Straumann', position: 2 },
        { name: 'Osstem', position: 3 }
      ]
    }
  ].freeze

  module_function

  def specializations
    SPECIALIZATIONS.each_with_object({}) do |attributes, collection|
      collection[attributes[:name]] = Specialization.find_or_create_by!(name: attributes[:name]) do |specialization|
        specialization.category = attributes[:category]
      end
    end
  end

  def services
    SERVICES.each_with_object({}) do |attributes, collection|
      service = Service.find_or_create_by!(name: attributes[:name]) do |record|
        record.category = attributes[:category]
        record.description = attributes[:description]
      end
      variants(service, attributes[:variants])
      collection[attributes[:name]] = service
    end
  end

  def variants(service, list)
    list.each do |attributes|
      ServiceVariant.find_or_create_by!(service:, name: attributes[:name]) do |variant|
        variant.description = attributes[:description]
        variant.position = attributes[:position]
      end
    end
  end
end
