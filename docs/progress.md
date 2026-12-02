# Build progress

The initial build includes application monitoring, log operations and release checks, and infrastructure monitoring and paging. The Publitas pilot and production cutover need representative traffic and access to the target environment.

| Workstream | Status | Acceptance evidence |
| --- | --- | --- |
| Repository and Rails baseline | In progress | Clean checkout installs dependencies and the tests pass in CI. |
| Application monitoring | Planned | Real OTLP logs and spans reach the app. A filtered query leads to an alert and back to the evidence. |
| Log operations and release checks | Planned | Redaction precedes persistence. Sampling preserves metrics calculated upstream. Archive restore is verified. Advisory release checks distinguish regression, low traffic, and missing telemetry. |
| Infrastructure monitoring and paging | Planned | Metrics, integrations, and external probes are verified with known failures. Metric-based notifications continue while Rails and ClickHouse are offline. |
| Deployment and recovery | Planned | Compose and Kubernetes deploy cleanly. Access rules, backups, restore, upgrades, and an incident drill are verified. |
| Publitas pilot | Pending initial build and pilot access | Existing alerts and workflows are inventoried and compared under representative traffic before cutover. |

## Current work

- 2026-12-02 — Started an isolated local repository and recorded the delivery scope.
- 2026-12-02 — GitHub connector authenticated as `andrebras`. Repository created by the owner and connected to the local project.
