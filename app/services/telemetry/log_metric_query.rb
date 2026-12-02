module Telemetry
  class LogMetricQuery
    def initialize(client = Client.new)
      @client = client
    end

    def call(metric, filter)
      where, bindings = filter.conditions

      if metric.aggregation == "p95"
        value_filter = "AND isFinite(toFloat64OrNull(LogAttributes[{value_attribute:String}]))"
        bindings[:value_attribute] = metric.value_attribute
        value_expression = "quantile(0.95)(toFloat64OrNull(LogAttributes[{value_attribute:String}]))"
      else
        value_expression = "count()"
      end

      @client.select(<<~SQL, bindings).index_by { |row| row.fetch("bucket").to_i }
        SELECT intDiv(toUnixTimestamp(Timestamp), 60) * 60 AS bucket, count() AS samples,
          #{value_expression} AS value
        FROM railsdeck.otel_logs_before_sampling
        WHERE #{where} #{value_filter}
        GROUP BY bucket
        ORDER BY bucket
      SQL
    end
  end
end
