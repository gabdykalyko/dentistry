# frozen_string_literal: true

# Dentists already there get the suggestion for their specialities, so the
# procedure pages do not empty out. Unconfirmed: each is asked to check it.
# The table is a copy of Service::SUGGESTED_FOR as of this migration.
class SuggestProceduresToDentists < ActiveRecord::Migration[8.1]
  SUGGESTED_FOR = {
    'Терапия' => %w[terapevt endodontist detskiy-stomatolog],
    'Эндодонтия' => %w[terapevt endodontist detskiy-stomatolog],
    'Хирургия' => %w[hirurg implantolog],
    'Имплантология' => %w[implantolog],
    'Ортодонтия' => %w[ortodont],
    'Ортопедия' => %w[ortoped],
    'Пародонтология' => %w[parodontolog],
    'Гигиена' => %w[parodontolog terapevt detskiy-stomatolog],
    'Эстетика' => %w[terapevt ortoped],
    'Детская стоматология' => %w[detskiy-stomatolog]
  }.freeze

  def up
    pairs = SUGGESTED_FOR.flat_map { |category, slugs| slugs.map { |slug| "(#{quote(category)}, #{quote(slug)})" } }
    listed = SUGGESTED_FOR.keys.map { |category| quote(category) }.join(', ')

    # Data only, into the table created just before, which no running code reads
    # yet; a few rows per dentist.
    safety_assured do
      execute <<~SQL.squish
        INSERT INTO dentist_services (id, dentist_profile_id, service_id, created_at, updated_at)
        SELECT gen_random_uuid(), dentist_profiles.id, services.id, now(), now()
        FROM dentist_profiles CROSS JOIN services
        WHERE services.category NOT IN (#{listed})
          OR EXISTS (
            SELECT 1 FROM dentist_specializations
            JOIN specializations ON specializations.id = dentist_specializations.specialization_id
            JOIN (VALUES #{pairs.join(', ')}) AS suggested(category, slug) ON suggested.slug = specializations.slug
            WHERE dentist_specializations.dentist_profile_id = dentist_profiles.id
              AND suggested.category = services.category
          )
        ON CONFLICT DO NOTHING
      SQL
    end
  end

  def down
    safety_assured { execute 'DELETE FROM dentist_services' }
  end
end
