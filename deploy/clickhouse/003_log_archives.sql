CREATE TABLE IF NOT EXISTS railsdeck.otel_logs_archive AS railsdeck.otel_logs
ENGINE = MergeTree
PARTITION BY toDate(Timestamp)
ORDER BY (ServiceName, Timestamp, TraceId, SpanId)
TTL toDateTime(Timestamp) + INTERVAL 30 DAY;

CREATE TABLE IF NOT EXISTS railsdeck.otel_logs_restored (
    Timestamp DateTime64(9, 'UTC') CODEC(Delta(8), ZSTD(1)),
    TraceId String,
    SpanId String,
    TraceFlags UInt8,
    SeverityText LowCardinality(String),
    SeverityNumber UInt8,
    ServiceName LowCardinality(String),
    Body String CODEC(ZSTD(1)),
    ResourceSchemaUrl LowCardinality(String),
    ResourceAttributes Map(LowCardinality(String), String) CODEC(ZSTD(1)),
    ScopeSchemaUrl LowCardinality(String),
    ScopeName String,
    ScopeVersion LowCardinality(String),
    ScopeAttributes Map(LowCardinality(String), String) CODEC(ZSTD(1)),
    LogAttributes Map(LowCardinality(String), String) CODEC(ZSTD(1)),
    EventName String,
    RestoreId UUID,
    RestoredAt DateTime('UTC') DEFAULT now()
)
ENGINE = MergeTree
PARTITION BY toDate(RestoredAt)
ORDER BY (RestoreId, ServiceName, Timestamp, TraceId, SpanId)
TTL RestoredAt + INTERVAL 3 DAY;
