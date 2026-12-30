# frozen_string_literal: true

# A live database gets the catalogue's Kazakh names here; a fresh one through
# db:seed (db/seeds/catalogue.rb). A name typed in the panel is kept.
class FillSpecializationNameKk < ActiveRecord::Migration[8.1]
  NAMES = {
    'Терапевт' => 'Терапевт',
    'Хирург' => 'Хирург',
    'Ортодонт' => 'Ортодонт',
    'Ортопед' => 'Ортопед',
    'Пародонтолог' => 'Пародонтолог',
    'Детский стоматолог' => 'Балалар стоматологы',
    'Имплантолог' => 'Имплантолог',
    'Гнатолог' => 'Гнатолог',
    'Эндодонтист' => 'Эндодонтист'
  }.freeze

  def up
    NAMES.each do |name, name_kk|
      # Nine rows of a reference list, constants only.
      safety_assured do
        execute "UPDATE specializations SET name_kk = #{connection.quote(name_kk)} " \
                "WHERE name = #{connection.quote(name)} AND name_kk IS NULL"
      end
    end
  end

  def down; end
end
