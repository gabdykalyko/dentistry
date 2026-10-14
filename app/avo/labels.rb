# frozen_string_literal: true

module Avo
  # Russian labels for the enums the panel shows, from admin.enums in
  # config/locales/avo.ru.yml. Shaped for a select field's `options:` — label
  # to stored value — so a list reads "На проверке" and a form saves "pending".
  module Labels
    module_function

    def options(model, attribute)
      labels(model, attribute).invert
    end

    def labels(model, attribute)
      I18n.t("admin.enums.#{model}.#{attribute}", locale: :ru).transform_keys(&:to_s)
    end
  end
end
