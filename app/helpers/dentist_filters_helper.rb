# frozen_string_literal: true

module DentistFiltersHelper
  # Filters that survive when another one changes. `page` is deliberately not
  # here: changing a filter changes the result set, and page 4 of the old one
  # means nothing in the new one.
  CARRIED = %i[query sort district clinic_id date near].freeze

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

  def filter_chip_classes(active:)
    base = 'inline-flex items-center gap-1.5 rounded-full border px-4 py-2 text-sm transition'

    if active
      "#{base} border-pine bg-pine-tint font-medium text-pine-strong"
    else
      "#{base} border-line bg-surface text-ink hover:border-line-strong"
    end
  end
end
