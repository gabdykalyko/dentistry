# frozen_string_literal: true

module DentistFiltersHelper
  # Filters that survive when another one changes. `page` is deliberately not
  # here: changing a filter changes the result set, and page 4 of the old one
  # means nothing in the new one.
  CARRIED = %i[query sort district clinic_id date near price_max rating_min with_cases kids].freeze

  # A dentist listing address with some filters replaced. Passing nil for one
  # drops it, which is how a chip turns itself off.
  def dentists_filter_path(overrides = {})
    filters = params.permit(*CARRIED).to_h.symbolize_keys
                    .merge(overrides.symbolize_keys)
                    .compact_blank

    if params[:specialization_slug].present?
      city_specialization_dentists_path(
        city_slug: current_city_slug, specialization_slug: params[:specialization_slug], **filters
      )
    else
      city_dentists_path(city_slug: current_city_slug, **filters)
    end
  end

  # A chip that switches one filter on, or off again when it is on.
  def filter_chip_classes(active:)
    base = 'inline-flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-full border px-4 py-2 text-sm font-semibold transition'

    if active
      "#{base} border-ink bg-ink text-white hover:bg-ink-soft"
    else
      "#{base} border-line bg-surface text-ink hover:border-line-strong hover:bg-sand"
    end
  end

  # The summary over a list: "4 врача · цены от 8 000 до 15 000 ₸ · средняя
  # 11 700 ₸". Only what the data supports: no prices, no price line; one
  # price, no range.
  def listing_summary(total_count, prices)
    parts = [t('dentists.index.summary.count', count: total_count)]
    if prices
      parts << if prices.count > 1 && prices.from != prices.to
                 t('dentists.index.summary.range', from: money(prices.from), to: money(prices.to))
               else
                 t('dentists.index.summary.single', price: money(prices.from))
               end
      parts << t('dentists.index.summary.average', price: money(prices.average)) if prices.count > 2
    end
    parts.join(' · ')
  end
end
