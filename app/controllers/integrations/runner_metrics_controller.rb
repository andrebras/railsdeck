module Integrations
  class RunnerMetricsController < ActionController::API
    def show
      expected = ENV["RAILSDECK_INTERNAL_METRICS_TOKEN"]
      authorization = request.authorization.to_s
      unless expected.present? && authorization.start_with?("Bearer ") &&
          ActiveSupport::SecurityUtils.secure_compare(authorization.delete_prefix("Bearer "), expected)
        return head :unauthorized
      end

      repositories = RunnerJob.configured_repositories
      jobs = RunnerJob.where(repository: repositories, started_at: nil, completed_at: nil)
        .group(:repository)
        .pluck(:repository, Arel.sql("COUNT(*)"), Arel.sql("MIN(queued_at)"))
        .index_by(&:first)
      now = Time.current

      output = repositories.flat_map do |repository|
        _, count, oldest = jobs.fetch(repository, [ repository, 0, nil ])
        age = oldest ? [ now - oldest, 0 ].max : 0
        [
          "railsdeck_runner_queued_jobs{repository=\"#{repository}\"} #{count}",
          "railsdeck_runner_oldest_queued_seconds{repository=\"#{repository}\"} #{age.round(3)}"
        ]
      end

      render plain: (output + [ "" ]).join("\n"), content_type: "text/plain; version=0.0.4"
    end
  end
end
