# Build progress

Initial scope includes application monitoring, log operations and release checks, and infrastructure monitoring and paging. The production pilot requires representative traffic and access to the target environment.

| Workstream | Status | Evidence and remaining work |
| --- | --- | --- |
| Repository and Rails baseline | Implemented | Ruby 3.4.13, Rails 8.1.4.1, PostgreSQL, authenticated views, role-separated ClickHouse queries, and a repeatable native test run. GitHub CI passed the first Compose smoke test. |
| Application monitoring | In progress | Verified authenticated OTLP log search, full-count and rate charts, saved queries, correlated traces, and count-alert state changes. Deploy markers, recurring count checks, and Alertmanager delivery are implemented. Grouped exceptions and live tail remain. |
| Log operations and release checks | In progress | Default upstream redaction and advisory canary comparisons are verified. Configurable policy previews, pre-sampling summaries, retention routing, archive restore, and CI integration for release results remain. |
| Infrastructure monitoring and paging | In progress | The Collector exposes OTLP metrics to Prometheus. Rails shows scrape health and delivers log alert transitions to Alertmanager. External probes and Kubernetes, EC2, runner, Atlas, and CloudFront integrations remain. |
| Deployment and recovery | In progress | Compose configuration and CI smoke test are present. Verify the extended stack in CI and add Kubernetes manifests, access roles, backup and restore, and an upgrade drill. |
| Production pilot | Pending initial build and pilot access | Compare existing alerts and incident workflows under representative traffic before cutover. |

## Checkpoints

- 2026-12-02 — Created the project in `andrebras/railsdeck`. RailsDeck is the working name.
- 2026-12-02 — Verified the workflow using native PostgreSQL, ClickHouse, and OpenTelemetry Collector processes. A synthetic OTLP error arrives in the log explorer, opens its trace, and fires a count rule evaluated by Rails. On Ruby 3.4.13 there were 15 passing tests and 72 assertions with the integration test enabled. Rails eager loading also passed.

- 2026-12-02 — GitHub Actions passed lint, security checks, the PostgreSQL suite, and the original Compose smoke test.
- 2026-12-02 — Native integration now covers the Collector's default redaction, Prometheus scrape health, Alertmanager acceptance of a firing count rule, and a canary regression from real OTLP data. 21 tests and 103 assertions passed.
