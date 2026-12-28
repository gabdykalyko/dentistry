# frozen_string_literal: true

# A dentist is one person: two live requests of theirs may not overlap, at
# whatever clinic. The old unique index is per clinic, so overlaps across
# clinics may already exist. None is deleted or changed in status: all but one
# of each overlapping group is marked `overlap_allowed` and left for people to
# answer, and the guarantee holds for everything else.
class GuardDentistTimeAcrossClinics < ActiveRecord::Migration[8.1]
  VISIT = 30.minutes

  def up
    # For the uuid equality inside a GiST constraint. A trusted extension since
    # PostgreSQL 13: the database owner may create it.
    enable_extension 'btree_gist'
    add_column :appointments, :overlap_allowed, :boolean, default: false, null: false

    mark_existing_overlaps
    # Blocks writes while the index builds; the table holds a beta's requests.
    safety_assured do
      add_exclusion_constraint :appointments,
                               "dentist_profile_id WITH =, tsrange(requested_at, requested_at + interval '30 minutes') WITH &&",
                               using: :gist,
                               where: "status IN ('pending', 'confirmed') AND NOT overlap_allowed",
                               name: 'appointments_dentist_time_free'
    end
  end

  def down
    remove_exclusion_constraint :appointments, name: 'appointments_dentist_time_free'
    remove_column :appointments, :overlap_allowed
  end

  private

  # Within an overlap the confirmed request keeps the guarantee, then the older
  # one.
  def mark_existing_overlaps
    rows = select_rows(<<~SQL.squish)
      SELECT id, dentist_profile_id, requested_at FROM appointments
      WHERE status IN ('pending', 'confirmed')
      ORDER BY dentist_profile_id, (status <> 'confirmed'), created_at, id
    SQL

    later = overlapping(rows)
    return if later.empty?

    safety_assured do
      execute("UPDATE appointments SET overlap_allowed = TRUE WHERE id IN (#{later.map { |id| quote(id) }.join(', ')})")
    end
    say "#{later.size} existing requests overlap another one of the same dentist; kept and marked overlap_allowed"
  end

  def overlapping(rows)
    kept = Hash.new { |hash, dentist| hash[dentist] = [] }
    rows.filter_map do |id, dentist, at|
      at = at.to_time
      next id if kept[dentist].any? { |other| (other - at).abs < VISIT }

      kept[dentist] << at
      nil
    end
  end
end
