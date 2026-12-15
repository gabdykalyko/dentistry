# frozen_string_literal: true

puts 'Seeding database...'

SPECIALIZATIONS = [
  { name: 'Терапевт', category: 'Общая стоматология' },
  { name: 'Хирург', category: 'Хирургия' },
  { name: 'Ортодонт', category: 'Ортодонтия' },
  { name: 'Ортопед', category: 'Ортопедия' },
  { name: 'Пародонтолог', category: 'Пародонтология' },
  { name: 'Детский стоматолог', category: 'Детская стоматология' },
  { name: 'Имплантолог', category: 'Имплантология' },
  { name: 'Гнатолог', category: 'Функциональная стоматология' },
  { name: 'Эндодонтист', category: 'Терапия' }
].freeze

SERVICES = [
  {
    name: 'Лечение кариеса',
    category: 'Терапия',
    description: 'Лечение кариозных поражений зубов',
    variants: [
      { name: 'Поверхностный', position: 1 },
      { name: 'Средний', position: 2 },
      { name: 'Глубокий', position: 3 }
    ]
  },
  {
    name: 'Лечение пульпита',
    category: 'Терапия',
    description: 'Эндодонтическое лечение воспаления пульпы',
    variants: [
      { name: 'Под микроскопом', position: 1 },
      { name: 'Эндомотором', position: 2 }
    ]
  },
  {
    name: 'Установка импланта',
    category: 'Имплантология',
    description: 'Установка зубного импланта',
    variants: [
      { name: 'Nobel Biocare', position: 1 },
      { name: 'Straumann', position: 2 },
      { name: 'Osstem', position: 3 }
    ]
  }
].freeze

USERS = [
  {
    phone: '+77001234567',
    email: 'ivan.ivanov@dentistry.kz',
    first_name: 'Иван',
    last_name: 'Иванов',
    password: 'password123',
    dentist_profile: {
      years_of_experience: 10,
      bio: 'Специализируется на терапевтической стоматологии и эндодонтии. Спокойно ведет сложных пациентов.',
      status: :approved,
      specializations: %w[Терапевт Эндодонтист]
    }
  },
  {
    phone: '+77001234568',
    email: 'aliya.serik@dentistry.kz',
    first_name: 'Алия',
    last_name: 'Серик',
    password: 'password123',
    dentist_profile: {
      years_of_experience: 7,
      bio: 'Ортодонт, работает с подростками и взрослыми. Любит понятные планы лечения и долгосрочный результат.',
      status: :approved,
      specializations: ['Ортодонт']
    }
  },
  {
    phone: '+77001234569',
    email: 'timur.sapar@dentistry.kz',
    first_name: 'Тимур',
    last_name: 'Сапар',
    password: 'password123',
    dentist_profile: {
      years_of_experience: 12,
      bio: 'Имплантолог и хирург. Ведет удаление сложных зубов и имплантацию.',
      status: :approved,
      specializations: %w[Хирург Имплантолог]
    }
  },
  {
    phone: '+77001234570',
    email: 'dana.bek@dentistry.kz',
    first_name: 'Дана',
    last_name: 'Бек',
    password: 'password123',
    dentist_profile: {
      years_of_experience: 5,
      bio: 'Детский стоматолог с мягким подходом и акцентом на профилактику.',
      status: :approved,
      specializations: ['Детский стоматолог']
    }
  },
  {
    phone: '+77001234571',
    email: 'marat.nur@dentistry.kz',
    first_name: 'Марат',
    last_name: 'Нур',
    password: 'password123',
    dentist_profile: {
      years_of_experience: 14,
      bio: 'Ортопед и гнатолог. Помогает пациентам с полной реабилитацией и сложным протезированием.',
      status: :approved,
      specializations: %w[Ортопед Гнатолог]
    }
  },
  {
    phone: '+77001234572',
    email: 'admin.smile@dentistry.kz',
    first_name: 'Аружан',
    last_name: 'Ким',
    password: 'password123'
  },
  {
    phone: '+77001234573',
    email: 'admin.family@dentistry.kz',
    first_name: 'Руслан',
    last_name: 'Омаров',
    password: 'password123'
  }
].freeze

CLINICS = [
  {
    name: 'Стоматология Улыбка',
    description: 'Современная стоматологическая клиника с терапией, хирургией и ортопедией.',
    address: 'ул. Абая 150',
    city: 'Алматы',
    district: 'Бостандыкский район',
    coordinates: '43.240518, 76.889871',
    phone: '+77272345678',
    email: 'info@ulybka.kz',
    status: :approved,
    admin_email: 'admin.smile@dentistry.kz',
    branches: [
      { name: 'Улыбка Абая', address: 'ул. Абая 150', city: 'Алматы', phone: '+77272345678' }
    ],
    services: [
      { name: 'Лечение кариеса', variant: 'Средний', price_from: 12_000, price_to: 18_000 },
      { name: 'Лечение пульпита', variant: 'Под микроскопом', price_from: 18_000, price_to: 30_000 }
    ]
  },
  {
    name: 'Family Dental Clinic',
    description: 'Семейная клиника с акцентом на детскую стоматологию и ортодонтию.',
    address: 'пр. Назарбаева 88',
    city: 'Алматы',
    district: 'Медеуский район',
    coordinates: '43.256537, 76.946374',
    phone: '+77272340011',
    email: 'hello@familydental.kz',
    status: :approved,
    admin_email: 'admin.family@dentistry.kz',
    branches: [
      { name: 'Family Dental Центр', address: 'пр. Назарбаева 88', city: 'Алматы', phone: '+77272340011' },
      { name: 'Family Dental Юг', address: 'мкр. Самал 12', city: 'Алматы', phone: '+77272340012' }
    ],
    services: [
      { name: 'Лечение кариеса', variant: 'Поверхностный', price_from: 9_000, price_to: 14_000 },
      { name: 'Установка импланта', variant: 'Osstem', price_from: 180_000, price_to: 240_000 }
    ]
  },
  {
    name: 'Aстана Smile Studio',
    description: 'Клиника для сложных ортопедических и хирургических случаев.',
    address: 'ул. Кабанбай батыра 21',
    city: 'Астана',
    district: 'Есильский район',
    coordinates: '51.128207, 71.430411',
    phone: '+77172223344',
    email: 'contact@astanasmile.kz',
    status: :approved,
    admin_email: 'admin.smile@dentistry.kz',
    branches: [
      { name: 'Smile Studio Кабанбай', address: 'ул. Кабанбай батыра 21', city: 'Астана', phone: '+77172223344' }
    ],
    services: [
      { name: 'Установка импланта', variant: 'Straumann', price_from: 260_000, price_to: 340_000 },
      { name: 'Лечение пульпита', variant: 'Эндомотором', price_from: 16_000, price_to: 25_000 }
    ]
  }
].freeze

MEMBERSHIPS = [
  { clinic: 'Стоматология Улыбка', user_email: 'ivan.ivanov@dentistry.kz', consultation_price: 8_000 },
  { clinic: 'Стоматология Улыбка', user_email: 'marat.nur@dentistry.kz', consultation_price: 12_000 },
  { clinic: 'Family Dental Clinic', user_email: 'aliya.serik@dentistry.kz', consultation_price: 15_000 },
  { clinic: 'Family Dental Clinic', user_email: 'dana.bek@dentistry.kz' },
  { clinic: 'Aстана Smile Studio', user_email: 'timur.sapar@dentistry.kz', consultation_price: 10_000 },
  { clinic: 'Aстана Smile Studio', user_email: 'marat.nur@dentistry.kz', consultation_price: 9_000 }
].freeze

def create_specializations
  puts 'Creating specializations...'

  SPECIALIZATIONS.each_with_object({}) do |attributes, collection|
    collection[attributes[:name]] = Specialization.find_or_create_by!(name: attributes[:name]) do |specialization|
      specialization.category = attributes[:category]
    end
  end
end

# rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Metrics/BlockLength
def create_services
  puts 'Creating services...'

  SERVICES.each_with_object({}) do |attributes, collection|
    service = Service.find_or_create_by!(name: attributes[:name]) do |record|
      record.category = attributes[:category]
      record.description = attributes[:description]
    end

    attributes[:variants].each do |variant_attributes|
      ServiceVariant.find_or_create_by!(service: service, name: variant_attributes[:name]) do |variant|
        variant.description = variant_attributes[:description]
        variant.position = variant_attributes[:position]
      end
    end

    collection[attributes[:name]] = service
  end
end

def create_users_and_dentists(specializations)
  puts 'Creating users and dentist profiles...'

  USERS.each_with_object({}) do |attributes, collection|
    user = User.find_or_create_by!(phone: attributes[:phone]) do |record|
      record.email = attributes[:email]
      record.password = attributes[:password]
      record.first_name = attributes[:first_name]
      record.last_name = attributes[:last_name]
      record.phone_verified = true
      record.email_verified = true
    end

    dentist_profile_attributes = attributes[:dentist_profile]
    if dentist_profile_attributes
      dentist = DentistProfile.find_or_create_by!(user: user) do |record|
        record.years_of_experience = dentist_profile_attributes[:years_of_experience]
        record.bio = dentist_profile_attributes[:bio]
        record.status = dentist_profile_attributes[:status]
        record.submitted_at = 2.days.ago
        record.reviewed_at = 1.day.ago
      end

      dentist_profile_attributes[:specializations].each do |specialization_name|
        specialization = specializations.fetch(specialization_name)
        dentist.specializations << specialization unless dentist.specializations.exists?(id: specialization.id)
      end
    end

    collection[attributes[:email]] = user
  end
end

def create_clinics(users, services)
  puts 'Creating clinics, branches, and clinic services...'

  CLINICS.each_with_object({}) do |attributes, collection|
    clinic = Clinic.find_or_create_by!(name: attributes[:name]) do |record|
      record.description = attributes[:description]
      record.address = attributes[:address]
      record.city = attributes[:city]
      record.district = attributes[:district]
      record.coordinates = attributes[:coordinates]
      record.phone = attributes[:phone]
      record.email = attributes[:email]
      record.status = attributes[:status]
      record.submitted_at = 3.days.ago
      record.reviewed_at = 2.days.ago
    end

    admin = users.fetch(attributes[:admin_email])
    ClinicAdmin.find_or_create_by!(clinic: clinic, user: admin) do |record|
      record.status = :active
      record.role = :owner
      record.invited_by = admin
      record.invited_at = 3.days.ago
      record.accepted_at = 3.days.ago
    end

    attributes[:branches].each do |branch_attributes|
      ClinicBranch.find_or_create_by!(clinic: clinic, name: branch_attributes[:name]) do |record|
        record.address = branch_attributes[:address]
        record.city = branch_attributes[:city]
        record.phone = branch_attributes[:phone]
      end
    end

    attributes[:services].each do |service_attributes|
      service = services.fetch(service_attributes[:name])
      variant = service.service_variants.find_by!(name: service_attributes[:variant])

      ClinicService.find_or_create_by!(clinic: clinic, service: service, service_variant: variant) do |record|
        record.price_from = service_attributes[:price_from]
        record.price_to = service_attributes[:price_to]
      end
    end

    collection[attributes[:name]] = clinic
  end
end

def create_memberships(users, clinics)
  puts 'Linking dentists to clinics...'

  MEMBERSHIPS.each do |attributes|
    clinic = clinics.fetch(attributes[:clinic])
    dentist = users.fetch(attributes[:user_email]).dentist_profile

    ClinicMembership.find_or_create_by!(clinic: clinic, dentist_profile: dentist) do |record|
      record.status = :active
      record.confirmed_by_clinic_at = 2.days.ago
      record.confirmed_by_dentist_at = 2.days.ago
      record.clinic_branch = clinic.clinic_branches.first
      record.consultation_price = attributes.fetch(:consultation_price, nil)
    end
  end

  create_work_schedules
  create_opening_hours
  create_dentist_cases
end

# A couple of approved cases, so a profile has a portfolio locally.
def create_dentist_cases
  puts 'Creating dentist cases...'

  DentistProfile.approved.limit(3).each_with_index do |dentist, index|
    DentistCase.find_or_create_by!(dentist_profile: dentist, title: "Работа №#{index + 1}") do |record|
      record.status = :approved
      record.procedure_type = Service.order(:name).offset(index % [Service.count, 1].max).first&.name
      record.description = 'Лечение прошло за один визит, пациент вернулся на профилактику через полгода.'
      record.completed_at = (index + 1).months.ago
    end
  end
end

# Clinic doors, separate from when a given dentist is in.
def create_opening_hours
  puts 'Creating opening hours...'

  Clinic.approved.find_each.with_index do |clinic, index|
    if index.zero?
      (0..6).each do |weekday|
        OpeningHour.find_or_create_by!(clinic: clinic, weekday: weekday, opens_at: '00:00') do |record|
          record.closes_at = '23:59'
        end
      end
      next
    end

    (1..5).each do |weekday|
      OpeningHour.find_or_create_by!(clinic: clinic, weekday: weekday, opens_at: '09:00') do |record|
        record.closes_at = '20:00'
      end
    end
    OpeningHour.find_or_create_by!(clinic: clinic, weekday: 6, opens_at: '10:00') do |record|
      record.closes_at = '16:00'
    end
  end
end

# Weekday hours, so the booking form has real slots to offer locally.
def create_work_schedules
  puts 'Creating work schedules...'

  ClinicMembership.active.find_each do |membership|
    [1, 2, 3, 4, 5].each do |weekday|
      WorkSchedule.find_or_create_by!(clinic_membership: membership, weekday: weekday, starts_at: '09:00') do |record|
        record.ends_at = '17:00'
      end
    end
  end
end
# rubocop:enable Metrics/AbcSize, Metrics/MethodLength, Metrics/BlockLength

specializations = create_specializations
services = create_services

# A real deployment gets the reference lists above and nothing invented: no
# demo dentists or clinics a patient could book, and no admin with a known
# password. db:prepare runs this on a fresh production database.
if Rails.env.production? && ENV['SEED_DEMO'].blank?
  puts 'Production: reference data only (set SEED_DEMO=1 for the demo catalogue).'
  return
end

users = create_users_and_dentists(specializations)
clinics = create_clinics(users, services)
create_memberships(users, clinics)

require_relative 'seeds/journal'
JournalSeeds.call

require_relative 'seeds/procedure_guides'
ProcedureGuideSeeds.apply!

# Someone who can open /admin. Seeds are for development only; production gets
# its first admin from `rake staff:create_admin` (docs/deployment.md).
admin = User.find_or_create_by!(phone: '+77000000001') do |record|
  record.email = 'admin@dentistry.kz'
  record.password = 'password123'
  record.first_name = 'Админ'
  record.phone_verified = true
end
admin.update!(role: :admin) unless admin.admin?

puts 'Seeds completed!'
puts 'Demo password for all seeded users: password123'
puts 'Staff panel: /admin as +77000000001'
puts 'Seeded dentist profiles:'
USERS.select { |attributes| attributes[:dentist_profile] }.each do |attributes|
  puts "  - #{attributes[:first_name]} #{attributes[:last_name]} (#{attributes[:phone]})"
end
