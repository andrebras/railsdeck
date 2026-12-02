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

The background worker runs that evaluation every minute. Use the command to run an immediate test.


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

## Log-derived metrics and sampling

Choose **Create metric** from Logs Explorer to compute a count, rate, or p95 of a numeric log attribute. Metrics use a redacted pre-sampling buffer in ClickHouse and are recorded as one-minute points. The worker revisits the latest ten minutes to incorporate late arrivals. The input buffer expires after two hours through ClickHouse TTL merges. Producer-side drops and duplicate OTLP deliveries can affect these totals.

All received logs enter searchable storage by default. To preview retention with sampling across the whole installation, keeping all records at OpenTelemetry error severity or higher:

```sh
./script/configure_log_sampling 25
./script/configure_log_sampling 25 --apply
```

Sampling changes future searchable records and their alerts. Log-derived metrics use the pre-sampling buffer. Run the same command with `100 --apply` to return to full searchable ingest.

## GitHub Actions and external probes

To connect runner job telemetry, configure `RAILSDECK_GITHUB_WEBHOOK_SECRET` and a comma-separated `RAILSDECK_GITHUB_REPOSITORIES` allowlist. Add a GitHub JSON webhook for **Workflow jobs** at `https://<railsdeck-host>/integrations/github_actions/webhook`, with the same secret. The Metrics page links to the runner view, which distinguishes queue wait from job runtime and leaves a duration blank when its source timestamps are unavailable.

See the [independent probe deployment](deploy/probe/README.md) for HTTPS uptime and certificate checks on a separate host.

## Log archives

Archiving is optional. The local archive retains incoming redacted logs before sampling for 30 days. It consumes ClickHouse storage, so size the data volume accordingly.

```sh
./script/log_archive enable
./script/log_archive restore screenshot-demo 2026-12-01T10:00:00Z 2026-12-01T11:00:00Z
```

Search cold rows by selecting **Archive** in Logs Explorer and choosing their original time range. A restore copies the selected service and time range into an isolated result, accessible for three days using **Restored** and its restore ID. It leaves the searchable alerts' input unchanged. The archive begins with events received after enabling it. This installation keeps the archive on the local ClickHouse volume. Use a separate deployment backup to protect against volume loss.

See the [infrastructure integration examples](deploy/integrations/README.md) for Atlas, EC2, CloudFront, and Kubernetes.

## Backup and restore

Run the following on a Compose host with GNU coreutils and sufficient free storage. Stop ingestion and close the web and log worker for a maintenance-window backup if you require an aligned application and telemetry snapshot. The script captures PostgreSQL and ClickHouse sequentially.

```sh
./script/backup /secure/path/railsdeck-backup
```

Copy the resulting directory to encrypted storage outside the host. Preserve configuration and secrets separately. The backup includes Rails metadata, logs, spans, archived logs, and ClickHouse view definitions. It excludes Prometheus time series, Alertmanager runtime state, and in-flight Collector data. Back those up separately if you require them.

Restore into a clean Compose project. Start only its `postgres` and `clickhouse` services and wait for them to be healthy.

```sh
./script/restore_backup --into-empty-install /secure/path/railsdeck-backup
docker compose up -d --wait
```

Verify the restored account, saved filters, alerts, and a known log and trace. If a restore fails partway through, investigate the error and retry into another clean project. This script refuses to overwrite an existing data set.

CI can read the advisory result from `GET /deployments/:id/release_result` with the same bearer token used to record the deployment. The JSON includes the state, evaluation window, outcome counts, and failure rates when available. `advisory` is always true, so a client can surface the result in its run summary without coupling promotion to the monitoring service.

For a read-only collaborator, create an account with `railsdeck:user`, then assign its environment access, using `|` between environment names.

```sh
docker compose exec web bin/rails 'railsdeck:access[viewer@example.com,viewer,staging|test]'
```

Operators can configure rules and view all environments. Viewers can investigate their allowed environments. Use distinct OTLP credentials and deployments when different organisations must be isolated.

To alert on a log-derived metric, open the metric and choose **Create metric alert**. The rule evaluates its latest completed minute. Missing or stale points are shown as **Awaiting samples**. Matching-log count rules continue to use searchable logs.

To preview a different retention period for searchable logs, run `./script/configure_log_retention DAYS`. Add `--apply` to update ClickHouse's TTL. A shorter period can expire existing rows during merges. Archive and metric-input expiration are configured separately.

See the [Rails onboarding guide](docs/onboarding/rails.md) for request, job, SQL, and log correlation setup.

The [pilot checklist](docs/pilot.md) covers the evidence needed before replacing an existing monitoring workflow.

For service and environment overrides, copy [the routing policy example](deploy/log-routing/example.json) and run `./script/configure_log_routing PATH` before applying it with `--apply`. The preview shows the latest fifteen minutes of events and estimated searchable volumes. Always retain error-severity logs. A rule applies its retention to incoming searchable rows. On first activation the policy's default retention also applies to historic searchable rows. Use this same command for later policy changes.
