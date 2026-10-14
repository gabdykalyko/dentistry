# frozen_string_literal: true

# Migrations written before the gem arrived ran long ago on empty databases;
# only new ones are checked.
StrongMigrations.start_after = 20_261_014_180_000

# A migration waiting on a lock blocks every query behind it, so it gives up
# after ten seconds instead of taking the site down; the deploy fails and can
# simply be retried. A long data change is still allowed to run.
StrongMigrations.lock_timeout = 10.seconds
StrongMigrations.statement_timeout = 1.hour

# Fresh statistics after a new index, so the planner uses it straight away.
StrongMigrations.auto_analyze = true
