CREATE MATERIALIZED VIEW IF NOT EXISTS railsdeck.archive_ingest TO railsdeck.otel_logs_archive
DEFINER = CURRENT_USER SQL SECURITY DEFINER AS
SELECT *
FROM railsdeck.otel_logs_before_sampling;
