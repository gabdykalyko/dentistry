# frozen_string_literal: true

# Solid Queue keeps finished jobs for a day by default, and clears them only if
# you schedule the cleanup yourself — so "finished" would mean "sitting in
# solid_queue_jobs.arguments until someone remembers". The one job this app has
# carries a one-time code to a phone in that payload, so nothing is kept: a job
# that succeeded is deleted with the row.
#
# What this does not cover is a job that failed for good. Its row survives in
# solid_queue_failed_executions, arguments and all, which is the point of a
# failed job — but by the time anyone reads it the code inside is long past
# PhoneVerification::CODE_TTL and opens nothing.
Rails.application.config.solid_queue.preserve_finished_jobs = false
