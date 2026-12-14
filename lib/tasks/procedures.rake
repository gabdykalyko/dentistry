# frozen_string_literal: true

namespace :procedures do
  # The first guide texts for the catalogue's procedures (db/seeds/procedure_guides.rb).
  # Fills only empty fields, so it is safe to run on production and to run
  # again; the texts then wait for review in the staff panel.
  desc 'Fill the empty procedure guide texts (RU and KK) for the starting procedures'
  task guides: :environment do
    require Rails.root.join('db/seeds/procedure_guides').to_s

    filled = ProcedureGuideSeeds.apply!
    puts filled.any? ? "guides filled in: #{filled.join(', ')}" : 'nothing to fill: no matching services, or already filled'
  end
end
