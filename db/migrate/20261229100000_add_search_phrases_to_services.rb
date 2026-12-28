# frozen_string_literal: true

# The words of the front page's buttons, typed into search, found nothing. A
# running database gets them here (a fresh one from db:seed): each is added to
# what a procedure already has, so words typed in the panel stay.
class AddSearchPhrasesToServices < ActiveRecord::Migration[8.1]
  PHRASES = {
    'udalenie-zuba' => ['тіс жұлу'],
    'udalenie-zuba-mudrosti' => ['удалить зуб мудрости'],
    'ustanovka-implanta' => ['поставить имплант', 'имплант салдыру'],
    'koronka-na-zub' => ['коронка или протез', 'тәж немесе протез'],
    'brekety' => ['тістемді түзету'],
    'lechenie-desen' => ['кровоточат дёсны'],
    'professionalnaya-chistka-zubov' => ['тіс тазалату'],
    'lechenie-kariesa-molochnogo-zuba' => ['лечить зубы ребенку', 'балаға тіс емдеу']
  }.freeze

  def up
    PHRASES.each do |slug, phrases|
      phrases.each do |phrase|
        # A few dozen rows of a catalogue, one small update each.
        safety_assured do
          execute <<~SQL.squish
            UPDATE services SET keywords = concat_ws(', ', NULLIF(keywords, ''), #{quote(phrase)}), updated_at = NOW()
            WHERE slug = #{quote(slug)} AND position(#{quote(phrase)} IN COALESCE(keywords, '')) = 0
          SQL
        end
      end
    end
  end

  # Nothing to take back: the words are true of the procedures either way.
  def down; end
end
