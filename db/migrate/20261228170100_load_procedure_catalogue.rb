# frozen_string_literal: true

require Rails.root.join('db/seeds/catalogue').to_s

# The full list of procedures reaches a database that is already running: a
# fresh one gets it from db:seed instead. It adds what is missing and fills
# empty fields only, so clinics' prices, dentists' confirmed lists and anything
# edited in the panel stay. Runs once: a procedure removed in the panel later
# does not come back on the next deploy.
#
# It reads the current catalogue and models on purpose, rather than a copy of
# forty entries. If they stop matching this schema, empty this migration: the
# databases that needed it have run it.
class LoadProcedureCatalogue < ActiveRecord::Migration[8.1]
  def up
    [Service, ServiceVariant].each(&:reset_column_information)
    # A database with no procedures was never seeded and will be by db:seed.
    return unless Service.exists?

    Service.where(slug: 'lechenie-pulpita', category: 'Терапия').find_each { |service| service.update!(category: 'Эндодонтия') }
    CatalogueSeeds.services
    add_demo_prices if Rails.configuration.x.demo_data
  end

  # Nothing to take back: by then clinics may have priced these.
  def down; end

  private

  def add_demo_prices
    require Rails.root.join('db/seeds/demo_data').to_s
    DemoData::Prices.top_up! unless ENV['SEO_INDEXING'] == 'on'
  end
end
