# Build progress

Initial scope includes application monitoring, log operations and release checks, and infrastructure monitoring and paging. The production pilot requires representative traffic and access to the target environment.

| Workstream | Status | Evidence and remaining work |
| --- | --- | --- |
| Repository and Rails baseline | Implemented | Ruby 3.4.13, Rails 8.1.4.1, PostgreSQL, authenticated views, role-separated ClickHouse queries, and a repeatable native test run. GitHub CI includes a Compose smoke test. |
| Application monitoring | In progress | Verified authenticated OTLP log search, full-count and rate charts, saved queries, correlated traces, and count-alert state changes. Deploy markers, grouped exceptions, live tail, scheduling, and notification delivery remain. |
| Log operations and release checks | Planned | Verify upstream redaction, pre-sampling summaries, retention routing, archive restore, and advisory release checks for regressions, low traffic, and missing telemetry. |
| Infrastructure monitoring and paging | Planned | Build and verify Prometheus, Alertmanager, external probes, and Kubernetes, EC2, runner, Atlas, and CloudFront integrations. |
| Deployment and recovery | In progress | Compose configuration and CI smoke test are present. Verify Compose in CI and add Kubernetes manifests, access roles, backup and restore, and an upgrade drill. |
| Production pilot | Pending initial build and pilot access | Compare existing alerts and incident workflows under representative traffic before cutover. |

## Checkpoints

- 2026-12-02 — Created the project in `andrebras/railsdeck`. RailsDeck is the working name.
- 2026-12-02 — Verified the workflow using native PostgreSQL, ClickHouse, and OpenTelemetry Collector processes. A synthetic OTLP error arrives in the log explorer, opens its trace, and fires a count rule evaluated by Rails. On Ruby 3.4.13 there were 15 passing tests and 72 assertions with the integration test enabled. Rails eager loading also passed.
