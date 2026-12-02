class RunnerJob < ApplicationRecord
  def queue_seconds(now: Time.current)
    return unless queued_at && !(completed_at && !started_at)
    [ (started_at || now) - queued_at, 0 ].max
  end

  def running_seconds(now: Time.current)
    return unless started_at
    [ (completed_at || now) - started_at, 0 ].max
  end

  def status
    return conclusion.presence || "Completed" if completed_at
    return "In progress" if started_at

    "Queued"
  end
end
