# Build progress

Initial scope includes application monitoring, log operations and release checks, and infrastructure monitoring and paging. The production pilot requires representative traffic and access to the target environment.

| Workstream | Status | Evidence and remaining work |
| --- | --- | --- |
| Repository and Rails baseline | Implemented | Ruby 3.4.13, Rails 8.1.4.1, PostgreSQL, authenticated views, role-separated ClickHouse queries, and a repeatable native test run. GitHub CI passed the first Compose smoke test. |
| Application monitoring | In progress | Verified authenticated OTLP log search, full-count and rate charts, saved queries, correlated traces, and count-alert state changes. Deploy markers, grouped exceptions, operation summaries, facets, a refreshing live view of stored logs, and scheduled Alertmanager delivery are implemented. Rails onboarding and error-group resolution and regression handling remain. |
| Log operations and release checks | In progress | Default redaction, numeric log metrics, sampling preview and application, and advisory canary comparisons are verified. Per-service routing and retention, archive restore, and reading release results in CI remain. |
| Infrastructure monitoring and paging | In progress | Prometheus metrics and Alertmanager delivery are integrated. The independent HTTPS probe configuration passes validation, and the runner webhook handles signed retries and out-of-order events. Verify the probe delivery path and add Kubernetes, EC2, Atlas, and CloudFront integrations plus runner alerting. |
| Deployment and recovery | In progress | Compose configuration and CI smoke test are present. Verify the extended stack in CI and add Kubernetes manifests, access roles, backup and restore, and an upgrade drill. |
| Production pilot | Pending initial build and pilot access | Compare existing alerts and incident workflows under representative traffic before cutover. |

## Checkpoints

- 2026-12-02 — Created the project in `andrebras/railsdeck`. RailsDeck is the working name.
- 2026-12-02 — Verified the workflow using native PostgreSQL, ClickHouse, and OpenTelemetry Collector processes. A synthetic OTLP error arrives in the log explorer, opens its trace, and fires a count rule evaluated by Rails. On Ruby 3.4.13 there were 15 passing tests and 72 assertions with the integration test enabled. Rails eager loading also passed.

- 2026-12-02 — GitHub Actions passed lint, security checks, the PostgreSQL suite, and the original Compose smoke test.
- 2026-12-02 — Native integration now covers the Collector's default redaction, Prometheus scrape health, Alertmanager acceptance of a firing count rule, and a canary regression from real OTLP data. 21 tests and 103 assertions passed.

- 2026-12-02 — The second GitHub Actions run passed for redaction, deployment checks, metrics, and alert delivery. Native tests verified 25 tests and 131 assertions after adding the service catalog, grouped exceptions, pre-sampling metrics, and GitHub Actions runner timelines. In an isolated sampling test, both log events entered the metric input and only the error remained searchable. The probe and alert configuration passed validation.
