# frozen_string_literal: true

# Turns Russian and Kazakh names into URL slugs.
#
# Slugs end up in indexed URLs, so the mapping has to stay stable: changing a
# letter here changes an address someone may already have linked to. Add
# letters, do not rewrite existing ones.
module Slug
  TRANSLITERATION = {
    # Russian
    'а' => 'a', 'б' => 'b', 'в' => 'v', 'г' => 'g', 'д' => 'd', 'е' => 'e',
    'ё' => 'e', 'ж' => 'zh', 'з' => 'z', 'и' => 'i', 'й' => 'y', 'к' => 'k',
    'л' => 'l', 'м' => 'm', 'н' => 'n', 'о' => 'o', 'п' => 'p', 'р' => 'r',
    'с' => 's', 'т' => 't', 'у' => 'u', 'ф' => 'f', 'х' => 'h', 'ц' => 'c',
    'ч' => 'ch', 'ш' => 'sh', 'щ' => 'sch', 'ъ' => '', 'ы' => 'y', 'ь' => '',
    'э' => 'e', 'ю' => 'yu', 'я' => 'ya',
    # Kazakh-specific
    'ә' => 'a', 'ғ' => 'g', 'қ' => 'q', 'ң' => 'ng', 'ө' => 'o', 'ұ' => 'u',
    'ү' => 'u', 'һ' => 'h', 'і' => 'i'
  }.freeze

  module_function

  def call(value)
    value.to_s.unicode_normalize(:nfc).downcase.each_char.map do |char|
      TRANSLITERATION.fetch(char) { char.match?(/[a-z0-9]/) ? char : ' ' }
    end.join.squish.tr(' ', '-')
  end
end
