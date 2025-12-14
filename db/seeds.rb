# frozen_string_literal: true

puts 'Seeding database...'

# Specializations
puts 'Creating specializations...'
specializations = [
  { name: 'Терапевт', category: 'Общая стоматология' },
  { name: 'Хирург', category: 'Хирургия' },
  { name: 'Ортодонт', category: 'Ортодонтия' },
  { name: 'Ортопед', category: 'Ортопедия' },
  { name: 'Пародонтолог', category: 'Пародонтология' },
  { name: 'Детский стоматолог', category: 'Детская стоматология' },
  { name: 'Имплантолог', category: 'Имплантология' }
]

specializations.each do |spec|
  Specialization.find_or_create_by!(name: spec[:name]) do |s|
    s.category = spec[:category]
  end
end

# Services
puts 'Creating services...'
pulpit = Service.find_or_create_by!(name: 'Лечение пульпита') do |s|
  s.category = 'Терапия'
  s.description = 'Эндодонтическое лечение воспаления пульпы'
end

ServiceVariant.find_or_create_by!(service: pulpit, name: 'Под микроскопом') do |sv|
  sv.description = 'С использованием дентального микроскопа'
  sv.position = 1
end

ServiceVariant.find_or_create_by!(service: pulpit, name: 'Эндомотором') do |sv|
  sv.description = 'С использованием эндомотора'
  sv.position = 2
end

implant = Service.find_or_create_by!(name: 'Установка импланта') do |s|
  s.category = 'Имплантология'
  s.description = 'Установка зубного импланта'
end

%w[Nobel\ Biocare Straumann Osstem MIS].each_with_index do |name, index|
  ServiceVariant.find_or_create_by!(service: implant, name: name) do |sv|
    sv.position = index + 1
  end
end

# Test User
puts 'Creating test user...'
user = User.find_or_create_by!(phone: '+77001234567') do |u|
  u.email = 'test@dentistry.kz'
  u.password = 'password123'
  u.first_name = 'Иван'
  u.last_name = 'Иванов'
  u.phone_verified = true
  u.email_verified = true
end

# Test Dentist
puts 'Creating test dentist...'
dentist = DentistProfile.find_or_create_by!(user: user) do |d|
  d.years_of_experience = 10
  d.bio = 'Специализируюсь на терапевтической стоматологии. Работаю с пациентами всех возрастов.'
  d.status = :approved
  d.submitted_at = 1.day.ago
  d.reviewed_at = Time.current
end

dentist.specializations << Specialization.find_by(name: 'Терапевт') unless dentist.specializations.exists?(name: 'Терапевт')

# Test Clinic
puts 'Creating test clinic...'
clinic = Clinic.find_or_create_by!(name: 'Стоматология Улыбка') do |c|
  c.description = 'Современная стоматологическая клиника с опытными специалистами'
  c.address = 'ул. Абая 150'
  c.city = 'Алматы'
  c.phone = '+77272345678'
  c.email = 'info@ulybka.kz'
  c.status = :approved
  c.submitted_at = 2.days.ago
  c.reviewed_at = 1.day.ago
end

# Link user as clinic admin
ClinicAdmin.find_or_create_by!(clinic: clinic, user: user) do |ca|
  ca.status = :active
  ca.accepted_at = Time.current
end

# Link dentist to clinic
ClinicMembership.find_or_create_by!(clinic: clinic, dentist_profile: dentist) do |cm|
  cm.status = :active
  cm.confirmed_by_clinic_at = Time.current
  cm.confirmed_by_dentist_at = Time.current
end

# Clinic services
pulpit_microscope = ServiceVariant.find_by(service: pulpit, name: 'Под микроскопом')
ClinicService.find_or_create_by!(clinic: clinic, service: pulpit, service_variant: pulpit_microscope) do |cs|
  cs.price_from = 15_000
  cs.price_to = 25_000
end

puts 'Seeds completed!'
puts "Test user: phone: +77001234567, password: password123"
