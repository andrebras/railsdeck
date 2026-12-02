class RunnerJob < ApplicationRecord
  def self.configured_repositories
    ENV.fetch("RAILSDECK_GITHUB_REPOSITORIES", "").split(",")
      .map { |name| name.strip.downcase }
      .select { |name| /\A[a-z0-9._-]+\/[a-z0-9._-]+\z/.match?(name) }
      .uniq
  end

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
