module Telemetry
  class Errors
    LIMIT = 50

    def initialize(client = Client.new)
      @client = client
    end

    def groups(filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings)
        WITH indexOf(Events.Name, 'exception') AS exception_index,
          Events.Attributes[exception_index] AS exception_attributes
        SELECT ServiceName AS service, SpanName AS operation, #{LogFilter::ENVIRONMENT} AS environment,
          exception_attributes['exception.type'] AS exception_type,
          count() AS occurrences,
          formatDateTime(min(Timestamp), '%FT%T.%fZ', 'UTC') AS first_seen,
          formatDateTime(max(Timestamp), '%FT%T.%fZ', 'UTC') AS last_seen,
          argMax(TraceId, tuple(Timestamp, SpanId)) AS trace_id,
          argMax(exception_attributes['exception.message'], tuple(Timestamp, SpanId)) AS latest_message
        FROM railsdeck.otel_traces
        WHERE #{where} AND exception_index > 0
        GROUP BY service, operation, environment, exception_type
        ORDER BY occurrences DESC, last_seen DESC
        LIMIT #{LIMIT}
      SQL
    end
  end
end
