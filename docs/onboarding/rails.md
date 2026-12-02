# Connect a Rails application

Set up a trial with non-production data. Give the app a stable service name, set its environment, and deploy a version identifier that matches the version sent by CI.

## Trace Rails requests, jobs, and SQL

Add the OpenTelemetry SDK, OTLP exporter, and relevant instrumentation to the monitored application's Gemfile.

```ruby
gem "opentelemetry-sdk"
gem "opentelemetry-exporter-otlp"
gem "opentelemetry-instrumentation-rack"
gem "opentelemetry-instrumentation-action_pack"
gem "opentelemetry-instrumentation-active_record"
gem "opentelemetry-instrumentation-active_job"
```

Add an initializer such as `config/initializers/telemetry.rb`.

```ruby
require "opentelemetry/sdk"
require "opentelemetry/exporter/otlp"
require "opentelemetry/instrumentation/rack"
require "opentelemetry/instrumentation/action_pack"
require "opentelemetry/instrumentation/active_record"
require "opentelemetry/instrumentation/active_job"

OpenTelemetry::SDK.configure do |config|
  config.use "OpenTelemetry::Instrumentation::Rack"
  config.use "OpenTelemetry::Instrumentation::ActionPack"
  config.use "OpenTelemetry::Instrumentation::ActiveRecord"
  config.use "OpenTelemetry::Instrumentation::ActiveJob", span_naming: :job_class
end
```

In the monitored application's secret and environment configuration, set these values. The base HTTP endpoint omits the `/v1/traces` suffix. URL-encode values that are placed in OTLP environment headers.

```sh
OTEL_SERVICE_NAME=example-rails
OTEL_RESOURCE_ATTRIBUTES=deployment.environment.name=staging,service.version=abc123
OTEL_EXPORTER_OTLP_ENDPOINT=https://otlp.monitoring.example
OTEL_EXPORTER_OTLP_HEADERS=Authorization=Bearer%20YOUR_TOKEN
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
```

For a short staging check, set `OTEL_TRACES_SAMPLER=always_on` so the expected trace is captured. Make a request and run a background job. Check **Services** for incoming spans, then inspect the operation list and its trace. Verify that errors record an OTLP exception event with `exception.type`, and keep sensitive payloads and SQL parameters out of telemetry at the source.

## Add logs

RailsDeck receives OTLP logs. If your application writes structured JSON to stdout, use your host or Kubernetes Collector to read and forward it. Map the active span's trace and span identifiers to the OTLP record context, rather than leaving the IDs in the message body. Use the same service, environment, and version resource attributes as the traces.

Inside an instrumented request or job, the current context is available from `OpenTelemetry::Trace.current_span.context`. If it is valid, include `hex_trace_id` and `hex_span_id` as fields in the structured log record for the log agent to parse.

Use names such as `render_completed` and `render_failed` for operations you want to monitor. Map those names to the OTLP `eventName` field. Send one terminal outcome per operation. If you configure a rollout check, emit a heartbeat from each active version even during quiet periods.

See the [OpenTelemetry Ruby documentation](https://opentelemetry.io/docs/languages/ruby/) for instrumentation and version details.

### JSON lines configuration

The optional [Collector overlay](../../deploy/collector/rails_json.yml) reads a mounted Rails JSON Lines log file. It expects one object per line, with an RFC 3339 timestamp, a log level, and a message. The trace and span fields are optional outside instrumented work.

```json
{"timestamp":"2026-12-02T08:30:00Z","level":"ERROR","message":"Browser timed out","event":"render_failed","error_code":"browser_timeout","trace_id":"11111111111111111111111111111111","span_id":"2222222222222222"}
```

Set `RAILSDECK_RAILS_JSON_PATH`, `RAILSDECK_RAILS_LOG_SERVICE`, `RAILSDECK_RAILS_LOG_ENVIRONMENT`, and `RAILSDECK_RAILS_LOG_VERSION`. Make the chosen file readable by the Collector. Add `--config=<path-to-rails_json.yml>` after its main Collector configuration argument. This example tails new lines and keeps its position on disk. A malformed record is dropped. Test the format, permissions, and source redaction against a sample before enabling it in production.
