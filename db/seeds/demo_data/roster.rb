# frozen_string_literal: true

module DemoData
  # Who and what is invented. Surnames are made of words like "example",
  # "sample" and "mock-up", clinics are named after things that do not exist,
  # streets are not in any map, and phones use the unassigned +7 000 range, so
  # nothing here can be mistaken for, or reach, a real person or business.
  module Roster
    Clinic = Data.define(:name, :district, :address, :latitude, :longitude, :hours, :price_level)

    # Opening hours by pattern: weekday => [opens, closes]. Sunday is 0.
    HOURS = {
      round_the_clock: (0..6).to_h { |day| [day, %w[00:00 23:59]] },
      six_days: (1..5).to_h { |day| [day, %w[09:00 20:00]] }.merge(6 => %w[10:00 16:00]),
      every_day: (0..6).to_h { |day| [day, %w[09:00 21:00]] }
    }.freeze

    # Coordinates are only roughly the district's middle, for the map and «Рядом».
    CLINICS = [
      Clinic.new('Бумажный тюльпан', 'Алмалинский', 'ул. Вымышленная, 1', 43.2552, 76.9151, :six_days, 1.0),
      Clinic.new('Лунный бобр', 'Бостандыкский', 'пр. Демонстрационный, 12', 43.2247, 76.9048, :every_day, 1.15),
      Clinic.new('Синий жираф', 'Медеуский', 'ул. Бумажных Корабликов, 5', 43.2497, 76.9652, :six_days, 1.3),
      Clinic.new('Зубная черепаха', 'Ауэзовский', 'мкр. Пробный, 7', 43.2351, 76.8547, :every_day, 0.85),
      Clinic.new('Тёплый кактус', 'Жетысуский', 'ул. Макетная, 23', 43.2953, 76.9249, :six_days, 0.8),
      Clinic.new('Стеклянный ёж', 'Алатауский', 'ул. Черновиковая, 40', 43.2902, 76.8298, :six_days, 0.75),
      Clinic.new('Воздушный змей', 'Наурызбайский', 'мкр. Образцовый, 3', 43.2049, 76.8203, :six_days, 0.9),
      Clinic.new('Жёлтый дирижабль', 'Турксибский', 'пр. Примерный, 68', 43.3401, 76.9502, :every_day, 0.8),
      Clinic.new('Ночной пингвин', 'Бостандыкский', 'ул. Шаблонная, 15', 43.2184, 76.9187, :round_the_clock, 1.2),
      Clinic.new('Мятный компас', 'Алмалинский', 'ул. Эскизная, 9', 43.2608, 76.9301, :six_days, 1.05),
      Clinic.new('Горный одуванчик', 'Медеуский', 'пр. Вымышленный, 101', 43.2388, 76.9568, :every_day, 1.4),
      Clinic.new('Рыжий маяк', 'Ауэзовский', 'мкр. Тестовый, 21', 43.2269, 76.8619, :six_days, 0.95)
    ].freeze

    FEMALE_NAMES = %w[Айгерим Мадина Алия Динара Асель Жанна Камила Сауле Гульнар Елена
                      Ольга Айнур Томирис Виктория Зарина Меруерт Наталья Аружан Диана Лаура].freeze
    MALE_NAMES = %w[Нурлан Ерлан Арман Тимур Даурен Санжар Алексей Бауржан Асхат Руслан
                    Дмитрий Мирас Алмас Ильяс Сергей Канат Ануар Олжас Максат Андрей].freeze
    # [female form, male form]: every one is visibly a placeholder.
    SURNAMES = [
      %w[Примерова Примеров], %w[Образцова Образцов], %w[Тестбаева Тестбаев], %w[Макетова Макетов],
      %w[Шаблонова Шаблонов], %w[Демонстратова Демонстратов], %w[Вымышленова Вымышленов],
      %w[Черновикова Черновиков], %w[Эскизова Эскизов], %w[Пробникова Пробников]
    ].freeze

    DENTISTS = 40
    PATIENTS = 24

    # By specialization name (CatalogueSeeds).
    BIOS = {
      'Терапевт' => 'Лечу кариес и восстанавливаю зубы. Объясняю, что вижу, до начала лечения.',
      'Хирург' => 'Удаления, в том числе сложные. Подробно рассказываю, что делать после.',
      'Ортодонт' => 'Выравниваю прикус у подростков и взрослых: брекеты и элайнеры.',
      'Ортопед' => 'Коронки, виниры и протезы. Показываю план и цену по этапам.',
      'Пародонтолог' => 'Дёсны и профессиональная гигиена, поддерживающее лечение.',
      'Детский стоматолог' => 'Работаю с детьми без спешки: сначала знакомство, потом лечение.',
      'Имплантолог' => 'Имплантация с планированием по снимкам.',
      'Гнатолог' => 'Боль в суставе, щелчки и стираемость зубов.',
      'Эндодонтист' => 'Лечение каналов под увеличением, перелечивание.'
    }.freeze

    REVIEWS = [
      [5, 'Всё объяснили до начала, было не больно.', %w[painless explained]],
      [5, 'Приняли вовремя, цена совпала с названной.', %w[on_time price_as_quoted]],
      [4, 'Хороший врач, немного пришлось подождать.', %w[attentive]],
      [5, 'Очень внимательно, в кабинете чисто.', %w[attentive clean]],
      [3, 'Лечение нормальное, но приём задержали на двадцать минут.', %w[explained]],
      [5, nil, %w[painless clean]],
      [4, 'Понравилось, приду на осмотр через полгода.', %w[explained on_time]]
    ].freeze

    # Real before/after pairs from open-access articles (demo_data/images/cases,
    # cropped to one framing and tooth scale, colours untouched), one each on a
    # dentist (by number) whose speciality does that work. Not their work: the
    # pages say so and name the authors (`credit`). `service` is a catalogue slug.
    Case = Data.define(:pair, :title, :service, :dentist, :credit)

    BY4 = { 'licence' => 'CC BY 4.0', 'licence_url' => 'https://creativecommons.org/licenses/by/4.0/' }.freeze
    BY3 = { 'licence' => 'CC BY 3.0', 'licence_url' => 'https://creativecommons.org/licenses/by/3.0/' }.freeze

    CASES = [
      Case.new('restoration', 'Скол и потемневший передний зуб: реставрация композитом', 'restavraciya-zuba', 1,
               BY4.merge('authors' => 'Camillo D’Arcangelo, Matteo Buonvivere, Francesco De Angelis',
                         'article' => 'Anterior Esthetic Restorations with the Stratified Stamp Technique: A Case Report',
                         'url' => 'https://pmc.ncbi.nlm.nih.gov/articles/PMC11117549/')),
      Case.new('veneers', 'Композитные виниры на передние зубы', 'viniry', 13,
               BY3.merge('authors' => 'Dino Re, Gabriele Augusti, Massimo Amato, Giancarlo Riva, Davide Augusti',
                         'article' => 'Esthetic Rehabilitation of Anterior Teeth with Laminates Composite Veneers',
                         'url' => 'https://pmc.ncbi.nlm.nih.gov/articles/PMC4074967/'))
    ].freeze
  end
end
