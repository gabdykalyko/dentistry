# frozen_string_literal: true

# Where a request stands, as the steps a patient expects: sent → confirmed →
# the visit, or the point where it stopped (cancelled, or declined by the
# clinic, or nobody came). Each step is { key:, state:, at: } with state :done, :current,
# :todo or :stopped; the view draws them as a line of dots.
module VisitsHelper
  def visit_steps(visit)
    sent = { key: :sent, state: :done, at: visit.created_at }

    case visit.status
    when 'pending'
      [sent, { key: :confirmed, state: :current }, { key: :visit, state: :todo, at: visit.requested_at }]
    when 'confirmed'
      [sent, { key: :confirmed, state: :done, at: visit.responded_at },
       { key: :visit, state: visit.requested_at.future? ? :todo : :current, at: visit.requested_at }]
    when 'completed'
      [sent, { key: :confirmed, state: :done }, { key: :completed, state: :done, at: visit.requested_at }]
    else
      [sent, { key: visit.status.to_sym, state: :stopped, at: visit.responded_at }]
    end
  end

  # The badge beside the dentist's name.
  def visit_status_classes(visit)
    case visit.status
    when 'pending' then 'bg-warn-tint text-warn'
    when 'confirmed' then 'bg-pine-tint text-pine-strong'
    when 'completed' then 'bg-sand text-ink'
    else 'border border-line text-ink-faint'
    end
  end
end
