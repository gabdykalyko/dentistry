# frozen_string_literal: true

require 'rails_helper'
%w[20261229200100_add_clinic_to_days_off 20261229210100_index_appointments_on_service
   20261229220000_add_entered_by_to_appointments].each { |file| require Rails.root.join('db/migrate', file).to_s }

# Migrations with concurrent indexes run outside a transaction: one that stopped
# halfway on a busy table must finish on the next deploy by itself.
RSpec.describe 'Migrations run again after half a run', type: :model do
  self.use_transactional_tests = false

  let(:connection) { ActiveRecord::Base.connection }

  after { [AddClinicToDaysOff, IndexAppointmentsOnService, AddEnteredByToAppointments].each { |migration| up(migration) } }

  def up(migration) = ActiveRecord::Migration.suppress_messages { migration.new.migrate(:up) }

  def schema
    %w[days_off appointments].map do |table|
      [connection.columns(table).map(&:name), connection.indexes(table).map { |index| [index.name, index.where, index.valid?] },
       connection.foreign_keys(table).map { |key| [key.column, key.on_delete, key.validated?] }].map(&:to_set)
    end
  end

  def valid?(index)
    connection.select_value("SELECT indisvalid FROM pg_index WHERE indexrelid = '#{index}'::regclass")
  end

  it 'finishes when only the column was added', :aggregate_failures do
    before = schema
    connection.remove_foreign_key :days_off, :clinics
    connection.remove_index :days_off, :clinic_id
    connection.remove_index :appointments, :service_id
    connection.remove_foreign_key :appointments, column: :entered_by_id
    connection.remove_index :appointments, :entered_by_id
    [AddClinicToDaysOff, IndexAppointmentsOnService, AddEnteredByToAppointments].each { |migration| up(migration) }

    expect(schema).to eq(before)
  end

  # A concurrent build that failed leaves its index behind, unusable.
  it 'builds an unfinished index anew', :aggregate_failures do
    connection.remove_index :days_off, :clinic_id
    doctor = DentistProfile.create!(user: User.create!(first_name: 'Ерлан', telegram_id: 1, password: 'password123'), status: :approved)
    2.times { |day| doctor.days_off.create!(starts_on: Date.current + day, ends_on: Date.current + day) }
    broken = 'CREATE UNIQUE INDEX CONCURRENTLY index_days_off_on_clinic_id ON days_off ((1))'
    expect { connection.execute(broken) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect(valid?('index_days_off_on_clinic_id')).to be(false)

    up(AddClinicToDaysOff)
    expect(valid?('index_days_off_on_clinic_id')).to be(true)
  ensure
    User.destroy_all
  end

  it 'changes nothing when there is nothing left to do' do
    expect { [AddClinicToDaysOff, AddEnteredByToAppointments].each { |migration| up(migration) } }.not_to(change { schema })
  end
end
