# Pilot and cutover checks

Run RailsDeck alongside the existing stack. Leave existing pages and decision-making in place until the corresponding workflow passes. Start with one service and one environment.

| Check | Evidence to record |
| --- | --- |
| Connect an application | The service appears with the expected name and version. A known failed request or job links its exception, log, and trace. |
| Count and rate | Replay an agreed burst. Compare the count, error rate, and latency statistic to a known source and record any sampling or duplication differences. |
| Canary comparison | Compare stable and deployed versions on the same interval. Exercise healthy, regression, sparse traffic, and stale telemetry states. Keep the CI integration advisory during the pilot. |
| Alert routing | Trigger and recover a rule. Record receipt and escalation times using the real destination. Exercise silences and check for duplicate pages. |
| Outage | Stop Rails and ClickHouse in a controlled environment and verify a Prometheus notification still reaches the receiver. Stop the monitored deployment and verify the external probe alerts from its separate host. |
| Restore and upgrade | Back up an installation containing representative data. Restore it into a clean environment and run the next version's migrations. Verify filtered logs, traces, users, and rules before upgrading. |
| Capacity | Drive representative ingest and query load. Record ingest lag, queue use, dropped data, query p95, and disk growth. Check retention against the expected data volume. |

For a Screenshot Server trial, record the queue depth, oldest-job age, render duration, outcome events, and release version. A render-specific synthetic check needs the actual submit, completion, and validation endpoints. Start with a synthetic fixture the team has approved for the pilot.

For ImageServer, compare CloudFront 5xx and cache-hit time series against CloudWatch, and Atlas pressure against Atlas. For CI, compare GitHub runner wait and run times against workflow job timestamps. Confirm that the dashboards use the intended targets and definitions.

Start the first real incident drill only after the team has reviewed redaction for its actual telemetry and set an independent notification destination. Record which existing tool each verified workflow can replace.
