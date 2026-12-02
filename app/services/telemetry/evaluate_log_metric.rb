module Telemetry
  class EvaluateLogMetric
    def initialize(query: LogMetricQuery.new)
      @query = query
    end

    def call(metric, now: Time.current)
      to = (now - 30.seconds).beginning_of_minute
      return if metric.last_success_at && metric.last_success_at >= to

      from = [ to - 10.minutes, metric.created_at.ceil.beginning_of_minute + 1.minute ].max
      return if from >= to

      filter = LogFilter.new(metric.filters.symbolize_keys.merge(window: "15m", before: to.iso8601, after: from.iso8601), now: now)
      samples = @query.call(metric, filter)
      points = build_points(metric, from, to, samples)

      metric.with_lock do
        return if metric.last_success_at && metric.last_success_at >= to

        LogMetricPoint.upsert_all(points, unique_by: %i[ log_metric_id bucket ])
        metric.update!(last_success_at: to, last_error_at: nil)
      end
    rescue Client::Unavailable, LogFilter::Invalid
      metric.update!(last_error_at: now)
    end

    private

    def build_points(metric, from, to, samples)
      (from.to_i...to.to_i).step(60).map do |second|
        row = samples[second]
        count = row ? row.fetch("samples").to_i : 0
        value = case metric.aggregation
        when "count" then count
        when "rate" then count.fdiv(60)
        when "p95" then row&.fetch("value")&.to_f
        end

        { log_metric_id: metric.id, bucket: Time.at(second).utc, samples: count, value: value }
      end
    end
  end
end
