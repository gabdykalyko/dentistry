# frozen_string_literal: true

module DemoData
  # Invented prices for the demo clinics: the base below times the clinic's
  # price level. Not every clinic does everything, so lists differ. A procedure
  # a clinic already has a price for is left as it is.
  module Prices
    # By procedure slug, the first variant; each next one is a quarter dearer.
    BASE = {
      'konsultaciya-i-osmotr' => 4_000, 'pricelnyy-rentgen-snimok' => 2_000, 'panoramnyy-snimok' => 5_000, 'kompyuternaya-tomografiya-kt' => 12_000,
      'lechenie-kariesa' => 12_000, 'restavraciya-zuba' => 25_000, 'lechenie-klinovidnogo-defekta' => 12_000,
      'lechenie-pulpita' => 24_000, 'lechenie-vo-sne-sedaciya' => 40_000, 'lechenie-periodontita' => 25_000, 'perelechivanie-kanalov' => 30_000,
      'professionalnaya-chistka-zubov' => 14_000, 'ftorirovanie-zubov' => 6_000, 'lechenie-chuvstvitelnosti-zubov' => 7_000,
      'otbelivanie-zubov' => 45_000, 'viniry' => 60_000,
      'udalenie-zuba' => 9_000, 'udalenie-zuba-mudrosti' => 18_000, 'rezekciya-verhushki-kornya' => 35_000,
      'plastika-uzdechki' => 18_000, 'issechenie-kapyushona-nad-zubom' => 8_000, 'lechenie-flyusa' => 8_000,
      'ustanovka-implanta' => 190_000, 'kostnaya-plastika' => 90_000, 'sinus-lifting' => 100_000,
      'vse-zuby-na-implantah-all-on-4-all-on-6' => 1_200_000,
      'koronka-na-zub' => 45_000, 'koronka-na-implant' => 80_000, 'vkladka-v-zub' => 25_000,
      'mostovidnyy-protez' => 120_000, 'semnyy-protez' => 90_000, 'semnyy-protez-na-implantah' => 350_000,
      'brekety' => 250_000, 'elaynery' => 700_000, 'reteyner' => 30_000, 'plastinka-dlya-ispravleniya-prikusa' => 60_000,
      'lechenie-desen' => 10_000, 'chistka-parodontalnyh-karmanov-kyuretazh' => 8_000, 'shinirovanie-zubov' => 20_000,
      'lechenie-kariesa-molochnogo-zuba' => 9_000, 'lechenie-pulpita-molochnogo-zuba' => 16_000,
      'udalenie-molochnogo-zuba' => 5_000, 'germetizaciya-fissur' => 7_000,
      'kappa-ot-bruksizma' => 35_000, 'lechenie-sustava-chelyusti-vnchs' => 25_000
    }.freeze

    # The catalogue lists these from the dearest variant to the cheapest.
    DEAREST_FIRST = %w[ustanovka-implanta].freeze

    # Examples of what a clinic writes beside a price, at every other one.
    NOTES = {
      'lechenie-pulpita' => 'под микроскопом +15 000 ₸',
      'lechenie-periodontita' => 'от 4 каналов дороже',
      'perelechivanie-kanalov' => 'за один канал, каждый следующий +8 000 ₸',
      'lechenie-vo-sne-sedaciya' => 'анестезиолог оплачивается отдельно',
      'kompyuternaya-tomografiya-kt' => 'запись снимка на диск бесплатно'
    }.freeze

    module_function

    # Every demo clinic that exists, by its number in the roster.
    def top_up!
      Roster::CLINICS.each_with_index do |spec, index|
        clinic = ::Clinic.find_by(id: DemoData.id(:clinic, index + 1))
        next unless clinic

        add(clinic, spec, index + 1)
        annotate(clinic) if index.even?
      end
    end

    def add(clinic, spec, number)
      priced = clinic.clinic_services.pluck(:service_id).to_set
      ::Service.where(slug: BASE.keys).in_catalogue_order.includes(:service_variants).each do |service|
        next if priced.include?(service.id) || skipped?(service, number)

        add_variants(clinic, service, BASE.fetch(service.slug) * spec.price_level)
      end
    end

    def annotate(clinic)
      clinic.clinic_services.includes(:service).where(notes: nil).find_each do |row|
        note = NOTES[row.service.slug]
        row.update!(notes: note) if note
      end
    end

    # The three the catalogue started with are at every clinic; each of the
    # others is missing at about one in five.
    def skipped?(service, number)
      %w[lechenie-kariesa lechenie-pulpita ustanovka-implanta konsultaciya-i-osmotr].exclude?(service.slug) &&
        ((service.position + number) % 5).zero?
    end

    def add_variants(clinic, service, price)
      variants = service.service_variants.to_a
      variants.reverse! if DEAREST_FIRST.include?(service.slug)
      variants.each_with_index do |variant, step|
        from = (price * (1 + (step * 0.25))).round(-2)
        clinic.clinic_services.create!(service:, service_variant: variant, price_from: from,
                                       price_to: (from * 1.4).round(-2))
      end
    end
  end
end
