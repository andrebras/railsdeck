# Architecture

Rails provides service onboarding, investigations, and configuration. PostgreSQL owns accounts, access, saved queries, rule definitions, and deploy history. An OpenTelemetry Collector receives OTLP. ClickHouse stores logs and spans. Prometheus evaluates metric rules, and Alertmanager delivers notifications. An externally hosted probe and notification path detect outages of the monitoring installation.

A single shared service and environment scope follows a user from an alert or deploy into the logs and trace. Services can be instrumented in any language. Rails onboarding provides conventions for request, job, exception, and deploy telemetry.

## Reliability and data handling

- Keep OTLP and database write paths independent of the Rails web process.
- Scope all queries to the user's authorized data. Bind filters as query parameters and enforce time, row, and execution limits.
- Authenticate collectors and keep infrastructure endpoints private. Separate telemetry writer and reader accounts.
- Apply redaction upstream of persistent queues, storage, and archives. Test under representative payloads.
- Distinguish no matching events, insufficient traffic, stale ingestion, and rule evaluation failures.
- Record retry and delivery semantics. Treat retries, delayed events, and duplicates as normal inputs to tests.
- A release check begins in advisory mode. Promotion gates require a validated telemetry source, sufficient traffic, and an explicit timeout policy.

Architectural changes and validation results belong in the repository alongside the implementation.

## First-pass redaction and notification delivery

The shipped Collector drops common secrets from resource, log, span, span event, and metric attributes before batching or disk-backed export. It also masks bearer tokens in string log bodies. It cannot infer arbitrary sensitive fields in nested bodies, messages, URLs, or stack traces. Configure redaction at the producer for those fields and test representative payloads before production use.

A separate Rails worker evaluates searchable-log alerts once per minute and refreshes firing alerts in Alertmanager. A failed query remains visible and keeps any active alert open. Alertmanager groups, routes, and silences alerts. A configured external receiver is needed for notifications. Prometheus evaluates infrastructure rules independently of the Rails worker, PostgreSQL, and ClickHouse.
