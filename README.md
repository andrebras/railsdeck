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

## Deploy markers and alert routing

Set `RAILSDECK_DEPLOY_TOKEN` in your CI secret store to the value configured on the RailsDeck instance. After deploying, call:

```sh
./script/record_deployment "$RAILSDECK_URL" screenshot-server production "$GITHUB_SHA" "$GITHUB_RUN_ID"
```

Set `service.version` in OTLP resources to the same version passed to the command. Recorded deploys appear in the **Deployments** view and alongside matching log activity.

The Compose stack includes Prometheus, Alertmanager, and a separate worker that evaluates log rules every minute. The default Alertmanager receiver delivers no notifications. To enable actual delivery, supply an Alertmanager configuration via `RAILSDECK_ALERTMANAGER_CONFIG` and set `RAILSDECK_PUBLIC_URL` to the URL users can open. Verify the destination with a synthetic alert before depending on it. The Metrics page shows scrape health. The local Prometheus and Alertmanager interfaces are available on loopback ports 9090 and 9093.

To prepare an advisory rollout check, open **Deployments → Set up release check**. Specify success, failure, and heartbeat OTLP event names. Send the actual deployed and stable versions with `record_deployment ... --stable-version "$STABLE_VERSION"`. Both versions must emit one outcome per operation and a heartbeat at least once per minute even while idle. The result uses the latest 15 minutes after the deploy, with a 30-second allowance for late events. Inspect the result on the deployment page. This preview does not gate promotion from CI.
