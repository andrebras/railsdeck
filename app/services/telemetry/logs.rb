module Telemetry
  class Logs
    LIMIT = 100
    FIELDS = <<~SQL.freeze
      formatDateTime(Timestamp, '%FT%T.%fZ', 'UTC') AS timestamp, ServiceName AS service,
      SeverityText AS severity, SeverityNumber AS severity_number, Body AS body,
      TraceId AS trace_id, SpanId AS span_id, EventName AS event_name,
      LogAttributes AS attributes, #{LogFilter::ENVIRONMENT} AS environment
    SQL

    def initialize(client = Client.new)
      @client = client
    end

    def search(filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings)
        SELECT #{FIELDS}
        FROM railsdeck.otel_logs
        WHERE #{where}
        ORDER BY Timestamp DESC, ServiceName, TraceId, SpanId
        LIMIT #{LIMIT + 1}
      SQL
    end

    def count(filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings).first.fetch("count").to_i
        SELECT count() AS count
        FROM railsdeck.otel_logs
        WHERE #{where}
      SQL
    end

    def histogram(filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings.merge(bucket_seconds: filter.bucket_seconds))
        SELECT intDiv(toUnixTimestamp(Timestamp), {bucket_seconds:UInt32}) * {bucket_seconds:UInt32} AS bucket,
          count() AS count
        FROM railsdeck.otel_logs
        WHERE #{where}
        GROUP BY bucket
        ORDER BY bucket
      SQL
    end

    def related(trace_id, filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings.merge(trace_id: trace_id))
        SELECT #{FIELDS}
        FROM railsdeck.otel_logs
        WHERE #{where} AND TraceId = {trace_id:String}
        ORDER BY Timestamp ASC, ServiceName, SpanId
        LIMIT #{LIMIT + 1}
      SQL
    end
  end
end
