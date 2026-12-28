# frozen_string_literal: true

# Invented data for the dev/demo server (db/seeds/demo_data.rb). Both tasks
# refuse unless DEMO_DATA=on.
namespace :demo do
  desc 'Fill the dev/demo server with invented clinics, dentists and bookings (needs DEMO_DATA=on; safe to repeat)'
  task fill: :environment do
    require Rails.root.join('db/seeds/demo_data').to_s

    puts "demo data in place: #{DemoData.fill!.to_json}"
  rescue DemoData::Refused => e
    abort "refused: #{e.message}"
  end

  desc 'Remove only the demo data; real accounts stay (needs DEMO_DATA=on)'
  task remove: :environment do
    require Rails.root.join('db/seeds/demo_data').to_s

    puts "demo data removed: #{DemoData.remove!.to_json}"
  rescue DemoData::Refused => e
    abort "refused: #{e.message}"
  end
end
