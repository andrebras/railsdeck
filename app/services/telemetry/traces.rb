module Telemetry
  class Traces
    LIMIT = 500
    ID_PATTERN = /\A[0-9a-f]{32}\z/

    def initialize(client = Client.new)
      @client = client
    end

    def find(trace_id, filter)
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings.merge(trace_id: trace_id))
        SELECT formatDateTime(Timestamp, '%FT%T.%fZ', 'UTC') AS timestamp,
          toUnixTimestamp64Nano(Timestamp) AS timestamp_ns, TraceId AS trace_id,
          SpanId AS span_id, ParentSpanId AS parent_span_id, SpanName AS name,
          ServiceName AS service, SpanKind AS kind, StatusCode AS status,
          Duration AS duration_ns, SpanAttributes AS attributes
        FROM railsdeck.otel_traces
        WHERE #{where} AND TraceId = {trace_id:String}
        ORDER BY Timestamp ASC, SpanId
        LIMIT #{LIMIT + 1}
      SQL
    end
  end
end
