module Metrics
  module Dashboards
    CATALOG = {
      "collector" => {
        title: "Telemetry pipeline",
        panels: {
          "Export queue used (%)" => "railsdeck:collector_export_queue_ratio * 100",
          "Records that could not be enqueued in five minutes" => 'sum by (instance, exporter) (increase({job="otel-collector",__name__=~"otelcol_exporter_enqueue_failed_(log_records|spans|metric_points)(_total)?"}[5m]))'
        }
      },
      "kubernetes" => {
        title: "Kubernetes",
        panels: {
          "Available replicas" => "sum by (namespace) (kube_deployment_status_replicas_available)",
          "Container restarts in 15 minutes" => "sum by (namespace) (increase(kube_pod_container_status_restarts_total[15m]))"
        }
      },
      "atlas" => {
        title: "MongoDB Atlas",
        panels: {
          "Resident memory (MiB)" => 'mongodb_mem_resident{job="atlas"}',
          "WiredTiger cache (MiB)" => 'mongodb_wiredTiger_cache_bytes_currently_in_the_cache{job="atlas"} / 1048576'
        }
      },
      "cloudfront" => {
        title: "CloudFront",
        panels: {
          "5xx error rate (%)" => '{__name__=~"aws_cloudfront_5xx_?error_rate_average|aws_cloudfront_5xx_?error_rate_avg"}',
          "Cache hit rate (%)" => "aws_cloudfront_cache_hit_rate_average"
        }
      },
      "ec2" => {
        title: "EC2",
        panels: {
          "CPU utilization (%)" => '{__name__=~"aws_ec2_cpu_?utilization_average"}',
          "Failed status check" => "aws_ec2_status_check_failed_maximum"
        }
      }
    }.freeze
  end
end
