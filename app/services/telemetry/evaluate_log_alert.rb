module Telemetry
  class EvaluateLogAlert
    def initialize(logs: Logs.new)
      @logs = logs
    end

    def call(alert, now: Time.current)
      return if alert.last_evaluated_at && alert.last_evaluated_at >= now

      filter = LogFilter.new(alert.filters.symbolize_keys, now: now)
      count = @logs.count(filter)
      record(alert, now, count: count, state: count >= alert.threshold ? "firing" : "healthy")
    rescue Client::Unavailable, LogFilter::Invalid
      record(alert, now, count: nil, state: "evaluation_failed")
    end

    private

    def record(alert, now, count:, state:)
      alert.with_lock do
        return unless alert.enabled
        return if alert.last_evaluated_at && alert.last_evaluated_at >= now

        firing_since = case state
        when "firing"
          alert.firing_since || now
        when "evaluation_failed"
          alert.firing_since
        end
        alert.update!(state: state, last_count: count, last_evaluated_at: now, firing_since: firing_since)
      end
    end
  end
end
