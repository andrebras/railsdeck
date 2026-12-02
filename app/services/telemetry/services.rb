module Telemetry
  class Services
    def initialize(client = Client.new)
      @client = client
    end

    def discover(filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings)
        SELECT ServiceName AS service, environment,
          sum(log_events) AS log_events, sum(spans) AS spans
        FROM (
          SELECT ServiceName, #{LogFilter::ENVIRONMENT} AS environment, count() AS log_events, toUInt64(0) AS spans
          FROM railsdeck.otel_logs
          WHERE #{where}
          GROUP BY ServiceName, environment
          UNION ALL
          SELECT ServiceName, #{LogFilter::ENVIRONMENT} AS environment, toUInt64(0) AS log_events, count() AS spans
          FROM railsdeck.otel_traces
          WHERE #{where}
          GROUP BY ServiceName, environment
        )
        WHERE notEmpty(ServiceName)
        GROUP BY service, environment
        ORDER BY service, environment
        LIMIT 100
      SQL
    end

    def operations(filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings)
        SELECT SpanName AS operation, SpanKind AS kind, count() AS samples,
          countIf(lowerUTF8(StatusCode) = 'error') AS errors,
          quantile(0.95)(Duration) / 1000000 AS p95_ms,
          sum(Duration) / 1000000 AS total_ms
        FROM railsdeck.otel_traces
        WHERE #{where}
        GROUP BY operation, kind
        ORDER BY total_ms DESC
        LIMIT 50
      SQL
    end
  end
end
