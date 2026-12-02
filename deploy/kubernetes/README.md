# Kubernetes deployment

This example deploys the stateless Rails web and log worker. Supply private PostgreSQL, ClickHouse, Prometheus, and Alertmanager endpoints, and deploy the OpenTelemetry Collector using its platform chart with this repository's pipeline. Use versioned persistent volumes and backup services for the stateful components.

1. Choose a namespace and a tested RailsDeck image digest. Set that digest in both the Kustomize image override and the migration Job.
2. Create `railsdeck-config` with `RAILSDECK_HOST`, `RAILS_FORCE_SSL=1`, `RAILSDECK_PUBLIC_URL`, `CLICKHOUSE_URL`, `PROMETHEUS_URL`, and `ALERTMANAGER_URL`.
3. Create `railsdeck-secrets` through your cluster's secret manager. Set `DATABASE_URL`, `CLICKHOUSE_PASSWORD`, and `SECRET_KEY_BASE`. Optional webhook credentials belong here too.
4. Apply the numbered ClickHouse SQL files with the schema administrator and configure the distinct reader and writer accounts. Update the Collector to send to the new schema after the migrations succeed.
5. Create the migration Job with `kubectl create -f migrate.yml`. Verify it completed before applying the workload with `kubectl apply -k .`.
6. Expose the web Service through your TLS ingress. Only expose OTLP on a trusted network or authenticated TLS ingress. Run the independent probe outside the cluster.

On upgrade, test migrations and rollback on a restored copy before changing the deployed image. Keep the worker at one replica until evaluation capacity and delivery behaviour are verified on the target deployment.

Each successful push to the main branch triggers an image build tagged with the full verified commit SHA. Check the image publication workflow and package access before applying the manifests. For an alternate registry, build the same revision with the included Dockerfile, push it to that registry, and use its digest.
