module Telemetry
  class Logs
    LIMIT = 100
    MAX_PAGE = 50
    SOURCES = { "searchable" => "otel_logs", "archive" => "otel_logs_archive", "restored" => "otel_logs_restored" }.freeze
    RESTORE_ID = /\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/
    FIELDS = <<~SQL.freeze
      formatDateTime(Timestamp, '%FT%T.%fZ', 'UTC') AS timestamp, ServiceName AS service,
      SeverityText AS severity, SeverityNumber AS severity_number, Body AS body,
      TraceId AS trace_id, SpanId AS span_id, EventName AS event_name,
      LogAttributes AS attributes, #{LogFilter::ENVIRONMENT} AS environment
    SQL

    def initialize(client = Client.new, source: "searchable", restore_id: nil)
      @client = client
      @table = SOURCES.fetch(source) { raise LogFilter::Invalid, "Choose a supported log source." }
      @restore_id = restore_id if source == "restored"
      if source == "restored" && (!@restore_id.is_a?(String) || !RESTORE_ID.match?(@restore_id))
        raise LogFilter::Invalid, "Enter a valid restore ID."
      end
    end

    def search(filter, page: 1)
      where, bindings = scoped_conditions(filter)

      @client.select(<<~SQL, bindings.merge(offset: (page - 1) * LIMIT))
        SELECT #{FIELDS}
        FROM railsdeck.#{@table}
        WHERE #{where}
        ORDER BY Timestamp DESC, ServiceName, TraceId, SpanId, cityHash64(Body, SeverityNumber, EventName)
        LIMIT #{LIMIT + 1} OFFSET {offset:UInt32}
      SQL
    end

    def count(filter)
      where, bindings = scoped_conditions(filter)

      @client.select(<<~SQL, bindings).first.fetch("count").to_i
        SELECT count() AS count
        FROM railsdeck.#{@table}
        WHERE #{where}
      SQL
    end

    def histogram(filter)
      where, bindings = scoped_conditions(filter)

      @client.select(<<~SQL, bindings.merge(bucket_seconds: filter.bucket_seconds))
        SELECT intDiv(toUnixTimestamp(Timestamp), {bucket_seconds:UInt32}) * {bucket_seconds:UInt32} AS bucket,
          count() AS count
        FROM railsdeck.#{@table}
        WHERE #{where}
        GROUP BY bucket
        ORDER BY bucket
      SQL
    end

    def related(trace_id, filter)
      where, bindings = scoped_conditions(filter)

      @client.select(<<~SQL, bindings.merge(trace_id: trace_id))
        SELECT #{FIELDS}
        FROM railsdeck.#{@table}
        WHERE #{where} AND TraceId = {trace_id:String}
        ORDER BY Timestamp ASC, ServiceName, SpanId
        LIMIT #{LIMIT + 1}
      SQL
    end

    private

    def scoped_conditions(filter)
      where, bindings = filter.conditions
      return [ where, bindings ] unless @restore_id

      [ where + " AND RestoreId = {restore_id:UUID}", bindings.merge(restore_id: @restore_id) ]
    end
  end
end
