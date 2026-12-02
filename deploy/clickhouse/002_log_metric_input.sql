CREATE TABLE IF NOT EXISTS railsdeck.otel_logs_before_sampling AS railsdeck.otel_logs
ENGINE = MergeTree
PARTITION BY toDate(Timestamp)
ORDER BY (ServiceName, Timestamp, TraceId, SpanId)
TTL toDateTime(Timestamp) + INTERVAL 2 HOUR
SETTINGS merge_with_ttl_timeout = 900;

CREATE MATERIALIZED VIEW IF NOT EXISTS railsdeck.searchable_logs
TO railsdeck.otel_logs
DEFINER = CURRENT_USER SQL SECURITY DEFINER AS
SELECT *
FROM railsdeck.otel_logs_before_sampling;
