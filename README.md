# RailsDeck

Self-hosted observability for application logs, traces, metrics, and releases. RailsDeck accepts OpenTelemetry from any language and aims to provide Rails-specific diagnostics for requests, jobs, and exceptions.

**Development preview.** See the [build tracker](docs/progress.md) for what has been built and verified.

## Run locally

Requirements are Docker with Compose, OpenSSL, and Python 3 for the synthetic telemetry sender.

```sh
./script/init_env
docker compose up -d --build --wait
docker compose exec web bin/rails 'railsdeck:user[admin@example.com]'
```

Sign in at <http://localhost:3000>. To send an example error and trace:

```sh
OTLP_TOKEN="$(sed -n 's/^OTLP_TOKEN=//p' .env)" ./script/send_demo_telemetry
```

Search for service `screenshot-demo` or filter the `error_code` attribute to `browser_timeout`. Open the trace from the matching log. Refresh after a few seconds if the Collector is still flushing its batch.

Choose **Create alert** from a search to create a count rule. The current preview can evaluate the rule on demand and shows its state under **Alerts**.

```sh
docker compose exec web bin/rails railsdeck:evaluate_log_alerts
```

Notification delivery and recurring evaluation are tracked in the build tracker.


The Compose file publishes Rails and OTLP on loopback. Keep the trial on loopback and use synthetic telemetry until ingestion redaction is verified. For real deployments, put the web and OTLP endpoints behind TLS, limit access to the private network, and configure the expected host and secure cookies with `RAILSDECK_HOST` and `RAILS_FORCE_SSL=1`. PostgreSQL and ClickHouse stay on the Compose network.

## Development

Use Ruby from `.ruby-version` and a PostgreSQL role with permission to create the development and test databases, or set `DATABASE_URL` to an existing database.

```sh
bundle install
bin/rails db:prepare
bin/rails test
bin/rails zeitwerk:check
bin/rubocop
bin/brakeman --no-pager
```

To run the OTLP integration test, start the Collector and ClickHouse and configure `OTLP_ENDPOINT`, `OTLP_TOKEN`, `CLICKHOUSE_URL`, and `CLICKHOUSE_PASSWORD` for the runner. Set `RAILSDECK_TELEMETRY_INTEGRATION=1` when running the tests. The test sends a synthetic error and exercises the authenticated log-to-trace workflow.

Licensed under the [MIT License](LICENSE).
