# frozen_string_literal: true

require 'rails_helper'

# The site promises two languages in its header. A missing key does not raise —
# it renders "translation missing: kk.filters.today" to a patient, or silently
# falls back to Russian on a page that says ҚАЗ at the top. Neither shows up in
# a request spec, so it is checked here.
RSpec.describe 'Translations' do
  # Keys built by interpolation (t("filters.sort_#{sort}")) cannot be checked
  # this way; they are covered by the request specs that render those pages.
  def used_keys
    pattern = /\bt\(\s*['"]([a-z0-9_.]+)['"]/
    sources = Rails.root.glob('app/{views,controllers,helpers}/**/*.{erb,rb}')

    sources.flat_map { |file| file.read.scan(pattern).flatten }.uniq.sort
  end

  it 'finds keys to check at all, so a broken scan cannot pass silently' do
    expect(used_keys.size).to be > 100
  end

  ApplicationController::PUBLIC_LOCALES.each do |locale|
    it "has every key the application asks for in #{locale}" do
      missing = used_keys.reject { |key| I18n.exists?(key, locale) }

      expect(missing).to be_empty, "#{locale} is missing: #{missing.join(', ')}"
    end
  end

  it 'says the same things in Kazakh as in Russian' do
    flatten = lambda do |hash, prefix = []|
      hash.flat_map do |key, value|
        value.is_a?(Hash) ? flatten.call(value, prefix + [key]) : [(prefix + [key]).join('.')]
      end
    end

    # Our own files, not the loaded backend: rails-i18n and Avo ship their own
    # ru and kk, and those legitimately differ from each other.
    load_file = ->(locale) { YAML.load_file(Rails.root.join("config/locales/#{locale}.yml")).fetch(locale.to_s) }
    russian = flatten.call(load_file.call(:ru))
    kazakh = flatten.call(load_file.call(:kk))

    # Plural forms legitimately differ — Russian has four, Kazakh two — so only
    # the branches above the plural leaves are compared.
    plural_leaves = /\.(one|few|many|other)$/
    expect(russian.grep_v(plural_leaves) - kazakh.grep_v(plural_leaves)).to be_empty
  end
end
