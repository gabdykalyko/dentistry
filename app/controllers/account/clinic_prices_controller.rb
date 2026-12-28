# frozen_string_literal: true

module Account
  # A clinic's prices from its page: add (or change) one procedure's price,
  # remove one. The rules are the app's (Clinics::Services::ClinicPrices).
  class ClinicPricesController < CabinetController
    before_action { redirect_to account_clinics_path if current_user.nil? }

    def create
      form = params.fetch(:clinic_service, {})
      prices_typed = [form[:price_from], form[:price_to]]
      from, to = prices_typed.map { |value| TengeAmount.parse(value) }
      wrong = prices_typed.zip([from, to]).find { |_, amount| amount == :invalid }
      return back(alert: t('cabinet.not_a_price', value: wrong.first)) if wrong

      result = prices.add(clinic_id: params[:clinic_id], service_variant_id: form[:service_variant_id],
                          price_from: from, price_to: to,
                          notes: form[:notes].to_s.strip.presence)
      answer(result)
    end

    def destroy
      answer(prices.remove(params[:id]))
    end

    private

    def prices
      Clinics::Services::ClinicPrices.new(current_user)
    end

    def back(**message)
      redirect_to account_clinic_path(id: params[:clinic_id]), status: :see_other, **message
    end

    def answer(result)
      message = if result.success? then { notice: t('cabinet.saved') }
                elsif result.errors&.of_kind?(:price_to, :below_price_from) then { alert: t('cabinet.price_range') }
                elsif result.error_code then { alert: t("cabinet.errors.#{result.error_code}", default: t('cabinet.failed')) }
                else { alert: t('cabinet.check_field', field: t("cabinet.fields.#{result.errors.first.attribute}")) }
                end
      back(**message)
    end
  end
end
