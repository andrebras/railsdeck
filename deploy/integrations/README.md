# Infrastructure metric sources

Connect an existing metrics stack or add only the collectors you need. The RailsDeck Metrics page shows scrape health for any job attached to its Prometheus instance. Use the private Prometheus UI or API to explore each integration's metrics.

| Source | Setup | Check |
| --- | --- | --- |
| Kubernetes | Add the [scrape job](kubernetes/prometheus.yml) for your kube-state-metrics service or configure its ServiceMonitor. Add the [optional rules](kubernetes/rules.yml) to the same Prometheus deployment. | Confirm deployment replica and container restart series appear, then test on a non-production deployment. |
| MongoDB Atlas | Enable the Atlas Prometheus integration. In the [example job](atlas/prometheus.yml), use your Atlas project discovery URL, username, and a mounted password file. Scope Atlas network access to the scraper or use the private discovery endpoint. | Confirm the `atlas` scrape job is green and metric timestamps are current. |
| CloudFront | Run the [CloudWatch exporter](cloudwatch/cloudfront.yml) with a read-only CloudWatch identity. The configuration uses the CloudFront global region. Enable CloudFront's additional metrics if you need cache hit rate and origin latency. | Compare request and 5xx statistics with CloudWatch for the same time range. |
| EC2 | Run the [CloudWatch exporter](cloudwatch/ec2.yml) in your instance region. Select the instance IDs to monitor in the exporter config if the account has other workloads. Add a node exporter if you need OS-level memory or filesystem metrics. | Confirm expected instance IDs and compare CPU and status checks with CloudWatch. |

The [CloudWatch Compose example](cloudwatch/compose.yml) binds its exporters to loopback. If Prometheus runs in a container, attach the exporters to its private network and use their service names as targets. Prefer workload identity in a deployed environment. The example uses a read-only mounted AWS profile directory for development. It needs `cloudwatch:ListMetrics`, `cloudwatch:GetMetricStatistics`, and `cloudwatch:GetMetricData` when the corresponding API mode is enabled. Restrict region, resources, and IAM actions where the AWS service supports it.

These configurations require validation with your cloud account and the actual scrape targets. Store credentials outside the repository. Validate Prometheus YAML with `promtool` before restarting it.

For GitHub runner paging, set a separate `RAILSDECK_INTERNAL_METRICS_TOKEN` and mount it in your Prometheus secret directory. Configure the [runner scrape](runners/prometheus.yml) and [queue rule](runners/rules.yml). The metrics reflect the workflow events RailsDeck has received. Compare queue counts with GitHub in the pilot before you depend on them to page.
