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
    require Rails.root.join('db/seeds/demo_data').to_s
    fold_pulpitis_variants
    add_demo_prices if Rails.configuration.x.demo_data
  end

  # Nothing to take back: by then clinics may have priced these.
  def down; end

  OLD_PULPITIS = ['Под микроскопом', 'Эндомотором'].freeze

  private

  # Pulpitis is priced without variants now. A clinic's rows become one «from -
  # to», and what told them apart goes into its note, so nothing a clinic typed
  # is lost (a note longer than the form allows is kept whole). Demo clinics'
  # prices are invented: they get the range and an example note.
  def fold_pulpitis_variants
    service = Service.find_by(slug: 'lechenie-pulpita')
    return unless service

    standard = service.service_variants.find_by!(name: ServiceVariant::STANDARD)
    old = service.service_variants.where(name: OLD_PULPITIS).to_a
    rows = ClinicService.where(service:, service_variant_id: [nil, standard.id, *old.map(&:id)]).to_a
    rows.group_by(&:clinic_id).each_value { |prices| fold(prices, standard, old.index_by(&:id)) }
    old.each(&:destroy!)
  end

  def fold(rows, standard, variants)
    return if rows.map(&:service_variant_id) == [standard.id]

    kept, *rest = rows.sort_by { |row| [row.price_from || Float::INFINITY, row.created_at] }
    note = (folded_note(rows, variants) unless DemoData.ids(:clinic).include?(kept.clinic_id))
    range = folded_range(rows)
    rest.each(&:destroy!)
    # update_columns: what is already stored is moved, not judged again.
    kept.update_columns(service_variant_id: standard.id, notes: note, updated_at: Time.current, **range) # rubocop:disable Rails/SkipsModelValidations
  end

  # The lowest «from» and the highest figure any row named; no «to» when the
  # rows had none and there is only one figure.
  def folded_range(rows)
    from = rows.filter_map(&:price_from).min
    top = rows.filter_map { |row| row.price_to || row.price_from }.max
    { price_from: from, price_to: (top if rows.any?(&:price_to) || top != from) }
  end

  def folded_note(rows, variants)
    parts = rows.sort_by { |row| variants[row.service_variant_id]&.position.to_i }.map do |row|
      label = variants[row.service_variant_id]&.name&.downcase
      label = [label, price_text(row)].compact.join(' ') if rows.size > 1
      [label, row.notes].compact_blank.join(', ')
    end
    parts.compact_blank.join('; ').presence
  end

  def price_text(row)
    amounts = [row.price_from, row.price_to].compact.uniq
    "#{amounts.map { |amount| ActiveSupport::NumberHelper.number_to_delimited(amount.to_i, delimiter: ' ') }.join('–')} ₸" if amounts.any?
  end

  def add_demo_prices
    DemoData::Prices.top_up! unless ENV['SEO_INDEXING'] == 'on'
  end
end
