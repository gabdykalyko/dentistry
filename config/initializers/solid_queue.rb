# frozen_string_literal: true

# Solid Queue keeps finished jobs for a day by default, and clears them only if
# you schedule the cleanup yourself — so "finished" would mean "sitting in
# solid_queue_jobs.arguments until someone remembers". Job arguments here are
# ids, but nothing needs keeping either, so a job that succeeded is deleted with
# the row. A job that failed for good survives in solid_queue_failed_executions,
# which is the point of a failed job.
Rails.application.config.solid_queue.preserve_finished_jobs = false
