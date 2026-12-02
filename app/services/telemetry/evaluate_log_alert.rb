module Telemetry
  class EvaluateLogAlert
    def initialize(logs: Logs.new)
      @logs = logs
    end

    def call(alert, now: Time.current)
      return if alert.last_evaluated_at && alert.last_evaluated_at >= now

      if alert.log_metric
        point = alert.log_metric.points.where(bucket: (now - 3.minutes)...now).order(:bucket).last
        return record(alert, now, value: nil, state: "awaiting_samples") if point&.value.nil?

        return record(alert, now, value: point.value, state: point.value >= alert.threshold ? "firing" : "healthy")
      end

      filter = LogFilter.new(alert.filters.symbolize_keys, now: now)
      count = @logs.count(filter)
      record(alert, now, count: count, state: count >= alert.threshold ? "firing" : "healthy")
    rescue Client::Unavailable, LogFilter::Invalid
      record(alert, now, count: nil, state: "evaluation_failed")
    end

    private

    def record(alert, now, state:, count: nil, value: nil)
      alert.with_lock do
        return unless alert.enabled
        return if alert.last_evaluated_at && alert.last_evaluated_at >= now

        firing_since = case state
        when "firing"
          alert.firing_since || now
        when "evaluation_failed", "awaiting_samples"
          alert.firing_since
        end
        alert.update!(state: state, last_count: count, last_metric_value: value, last_evaluated_at: now, firing_since: firing_since)
      end
    end
  end
end
