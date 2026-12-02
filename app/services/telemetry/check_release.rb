module Telemetry
  class CheckRelease
    Sample = Data.define(:successes, :failures, :latest_event_ns) do
      def total
        successes + failures
      end

      def error_rate
        failures.fdiv(total) * 100 if total.positive?
      end

      def current?(cutoff)
        latest_event_ns && latest_event_ns >= (cutoff.to_r * 1_000_000_000).to_i
      end
    end

    Result = Data.define(:state, :from, :to, :canary, :stable)

    def initialize(evidence: ReleaseEvidence.new)
      @evidence = evidence
    end

    def call(deployment, policy, now: Time.current)
      to = now - 30.seconds
      from = [ deployment.deployed_at, to - 15.minutes ].max

      if deployment.stable_version.blank?
        return Result.new(:baseline_required, from, to, nil, nil)
      end
      if to < deployment.deployed_at + 2.minutes
        return Result.new(:waiting_for_data, from, to, nil, nil)
      end

      rows = @evidence.call(deployment, policy, from: from, to: to)
      canary = sample(rows[deployment.version])
      stable = sample(rows[deployment.stable_version])
      cutoff = to - 2.minutes
      state = if !canary.current?(cutoff) || !stable.current?(cutoff)
        :telemetry_missing
      elsif canary.total < policy.minimum_events || stable.total < policy.minimum_events
        :waiting_for_data
      elsif canary.error_rate - stable.error_rate >= policy.maximum_increase
        :regression
      else
        :healthy
      end

      Result.new(state, from, to, canary, stable)
    rescue Client::Unavailable
      Result.new(:evaluation_failed, from, to, nil, nil)
    end

    private

    def sample(row)
      return Sample.new(0, 0, nil) if row.nil?

      Sample.new(row.fetch("successes").to_i, row.fetch("failures").to_i, row.fetch("latest_event_ns").to_i)
    end
  end
end
