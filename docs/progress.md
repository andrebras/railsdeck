# Build progress

Initial scope includes application monitoring, log operations and release checks, and infrastructure monitoring and paging. The production pilot requires representative traffic and access to the target environment.

| Workstream | Status | Evidence and remaining work |
| --- | --- | --- |
| Repository and Rails baseline | Implemented | Ruby 3.4.13, Rails 8.1.4.1, PostgreSQL, authenticated views, role-separated ClickHouse queries, and a repeatable native test run. GitHub CI passed the first Compose smoke test. |
| Application monitoring | In progress | Verified authenticated OTLP log search, full-count and rate charts, saved queries, correlated traces, and count-alert state changes. Deploy markers, grouped exceptions, operation summaries, facets, a refreshing live view of stored logs, and scheduled Alertmanager delivery are implemented. Includes a Rails onboarding guide and tested JSON Lines Collector configuration, error-group resolution, and regression indicators. |
| Log operations and release checks | In progress | Default redaction, numeric log metrics, sampling preview and application, and advisory canary comparisons are verified. Local archive search and restoration and an advisory CI API are implemented. The extended Compose smoke test passed an archive restore and a backup restore into a fresh project. Added alerts on log-derived metrics and a searchable-log retention preview. Service and environment routing with sampling and per-row retention is tested. Archives currently use local ClickHouse storage. |
| Infrastructure monitoring and paging | In progress | Prometheus metrics and Alertmanager delivery are integrated. The independent HTTPS probe configuration passes validation, and the runner webhook handles signed retries and out-of-order events. Kubernetes, EC2, Atlas, and CloudFront scrape examples and dashboards are included. A collector outage reached a local webhook through Prometheus and Alertmanager with neither Rails nor ClickHouse running. Includes a protected GitHub runner metrics endpoint, a queue-age rule, and Collector queue saturation and enqueue-failure alerts. Live provider and paging verification and a deployment-specific synthetic probe require a target environment. |
| Deployment and recovery | In progress | Compose and Kubernetes workload manifests, environment-scoped viewers, configuration audit history, and backup and restore tooling are implemented. The extended Compose test passed recovery. GitHub published a public, commit-tagged image. Cluster and representative-data upgrade drills remain. |
| Production pilot | Pending initial build and pilot access | Compare existing alerts and incident workflows under representative traffic before cutover. |

## Checkpoints

- 2026-12-02 — Created the project in `andrebras/railsdeck`. RailsDeck is the working name.
- 2026-12-02 — Verified the workflow using native PostgreSQL, ClickHouse, and OpenTelemetry Collector processes. A synthetic OTLP error arrives in the log explorer, opens its trace, and fires a count rule evaluated by Rails. On Ruby 3.4.13 there were 15 passing tests and 72 assertions with the integration test enabled. Rails eager loading also passed.

- 2026-12-02 — GitHub Actions passed lint, security checks, the PostgreSQL suite, and the original Compose smoke test.
- 2026-12-02 — Native integration now covers the Collector's default redaction, Prometheus scrape health, Alertmanager acceptance of a firing count rule, and a canary regression from real OTLP data. 21 tests and 103 assertions passed.

- 2026-12-02 — The second GitHub Actions run passed for redaction, deployment checks, metrics, and alert delivery. Native tests verified 25 tests and 131 assertions after adding the service catalog, grouped exceptions, pre-sampling metrics, and GitHub Actions runner timelines. In an isolated sampling test, both log events entered the metric input and only the error remained searchable. The probe and alert configuration passed validation.

- 2026-12-02 — Native integration passed 29 tests and 147 assertions, including ClickHouse enforcement of viewer scope and configuration audit events. Kubernetes workload schemas, Prometheus configuration, and external probe configuration passed validation. Cloud-backed integrations still need provider credentials and a target environment.

- 2026-12-02 — The fourth GitHub Actions run passed archive restore and PostgreSQL/ClickHouse backup recovery in a separate Compose project. The image publication workflow passed and the registry answered an anonymous manifest request.
- 2026-12-02 — Native integration passed 29 tests and 166 assertions, including a decimal-threshold alert on a log-derived metric, exception resolution, and infrastructure dashboard rendering. Chromium verified sign-in, log search, trace drilldown, live refresh, and mobile width. Prometheus rule tests and an independent webhook drill passed.

- 2026-12-02 — Native tests passed 30 tests and 174 assertions. A Rails JSON line reached ClickHouse with its event name and trace ID after redaction. Scoped routing kept the error with its three-day retention, excluded the non-error from search, and left both events available to log metrics. Chromium verified the service-first onboarding and investigation flow.

- 2026-12-02 — Verified the Rails onboarding initializer with real OpenTelemetry Ruby instrumentation and an Active Job span using the job class name.

- 2026-12-02 — Reworked the first investigation in a review branch. Common search controls stay visible, and the rest sit behind More filters. Investigators can group results, drill into a time bucket, page through older logs, inspect surrounding events, and preview a correlated trace without leaving the log results. The rollout decision depends on task-based review of this workflow.
