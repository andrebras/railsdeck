require "test_helper"
require "open3"
require "net/http"

class TelemetryInvestigationTest < ActionDispatch::IntegrationTest
  test "anonymous requests cannot investigate telemetry" do
    get logs_path
    assert_redirected_to new_session_path

    get trace_path("1" * 32)
    assert_redirected_to new_session_path
  end

  test "invalid filter responses do not need a connection to ClickHouse" do
    sign_in_as users(:one)

    get logs_path, params: { window: "2d" }
    assert_response :bad_request
    assert_select "[role=alert]", text: "Choose a supported time range."
  end

  test "a real OTLP event can be found with its correlated trace" do
    skip "Set RAILSDECK_TELEMETRY_INTEGRATION=1 with the Collector and ClickHouse running" unless ENV["RAILSDECK_TELEMETRY_INTEGRATION"] == "1"
    sign_in_as users(:one)

    stdout, stderr, status = Open3.capture3(Rails.root.join("script/send_demo_telemetry").to_s)
    assert status.success?, stderr
    trace_id = stdout.strip.split.last
    assert_match Telemetry::Traces::ID_PATTERN, trace_id

    filters = { service: "screenshot-demo", environment: "development", severity: "error",
                attribute: "error_code", value: "browser_timeout", q: "Browser timed out" }
    wait_for_export(trace_id, filters)

    get logs_path, params: filters
    assert_response :success
    trace_href = css_select("a").find { |link| link["href"].start_with?(trace_path(trace_id)) }&.[]("href")
    assert trace_href, "The filtered log should link to its trace"
    assert_select "h2", text: "Matching logs over time"
    assert_select ".histogram-hit-targets a[href*='after=']"
    assert_select "a", text: "Surrounding logs"
    get trace_href, headers: { "Turbo-Frame" => "log-trace-0" }
    assert_response :success
    assert_select "turbo-frame#log-trace-0", text: /RenderScreenshotJob/

    get logs_path, params: filters.merge(facet: "pattern")
    assert_response :success
    assert_select "h2", text: "Top message pattern values"
    assert_select "dt", text: "error_code"
    assert_select "dt", text: "authorization", count: 0
    assert_not_includes response.body, "demo-private-marker"
    post log_alerts_path, params: filters.merge(log_alert: { name: "Browser timeouts", threshold: 1 })
    assert_redirected_to log_alerts_path
    alert = users(:one).log_alerts.find_by!(name: "Browser timeouts")
    Telemetry::EvaluateLogAlert.new.call(alert)
    assert_equal "firing", alert.reload.state
    if ENV["ALERTMANAGER_URL"].present?
      Notifications::DeliverLogAlert.new.call(alert)
      assert_not_nil alert.reload.last_delivery_at
      assert alertmanager_contains?(alert.id), "Alertmanager should accept the firing rule"
    end
    assert_prometheus_scrape if ENV["PROMETHEUS_URL"].present?
    get log_alerts_path
    assert_select "a", text: "Browser timeouts", count: 1
    get trace_href
    assert_response :success
    assert_select "summary", text: "RenderScreenshotJob"
    assert_select "summary", text: "Browser timed out during screenshot render"
    assert_select "a", text: "Back to logs"

    get services_path
    assert_response :success
    assert_select "a", text: "screenshot-demo"
    get service_path(service: "screenshot-demo", environment: "development")
    assert_response :success
    assert_select "td", text: "RenderScreenshotJob"
    get errors_path(service: "screenshot-demo", environment: "development")
    assert_response :success
    assert_select "summary", text: "BrowserTimeout"
    token = css_select("form[action='#{resolve_errors_path}'] input[name='token']").first&.[]("value")
    assert token
    post resolve_errors_path, params: { token: token }
    assert_redirected_to errors_path
    assert AuditEvent.exists?(actor: users(:one), action: "exception_resolved")

    get errors_path(service: "screenshot-demo", environment: "development")
    assert_select "td", text: /Resolved/

    assert AuditEvent.exists?(actor: users(:one), action: "log_alert_created", record_id: alert.id)

    viewer = users(:two)
    viewer.update!(role: "viewer", allowed_environments: [ "staging" ])
    sign_in_as viewer
    get logs_path, params: filters
    assert_response :success
    assert_select "summary", text: "Browser timed out during screenshot render", count: 0

    viewer.update!(allowed_environments: [ "development" ])
    get logs_path, params: filters
    assert_response :success
    assert_select "summary", text: "Browser timed out during screenshot render"
  end

  test "builds a release result from real OTLP evidence" do
    skip "Set RAILSDECK_TELEMETRY_INTEGRATION=1 with the Collector and ClickHouse running" unless ENV["RAILSDECK_TELEMETRY_INTEGRATION"] == "1"
    sign_in_as users(:one)
    service = "release-test-#{SecureRandom.hex(5)}"
    now = Time.current
    release = Deployment.create!(service: service, environment: "test", version: "candidate",
      stable_version: "stable", external_id: "test-run", deployed_at: now - 5.minutes)
    policy = ReleasePolicy.create!(service: service, environment: "test", success_event: "completed",
      failure_event: "failed", heartbeat_event: "heartbeat", minimum_events: 2, maximum_increase: 5)
    send_release_events(service, "candidate", %w[failed failed heartbeat], now - 1.minute)
    send_release_events(service, "stable", %w[completed completed heartbeat], now - 1.minute)

    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 15
    loop do
      result = Telemetry::CheckRelease.new.call(release, policy, now: now)
      break if result.state == :regression

      flunk "Expected a regression after ingest, got #{result.state}" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
      sleep 0.3
    end

    get deployment_path(release)
    assert_response :success
    assert_select "strong", text: "Regression detected"
  end

  test "computes a log metric from an OTLP numeric field" do
    skip "Set RAILSDECK_TELEMETRY_INTEGRATION=1 with the Collector and ClickHouse running" unless ENV["RAILSDECK_TELEMETRY_INTEGRATION"] == "1"
    sign_in_as users(:one)
    service = "metric-test-#{SecureRandom.hex(5)}"
    now = Time.current.beginning_of_minute + 5.seconds
    recorded_at = now - 2.minutes
    metric = users(:one).log_metrics.create!(name: "Render time", filters: { service: service, event: "completed" },
      aggregation: "p95", value_attribute: "duration_ms", created_at: now - 5.minutes)
    send_release_events(service, "preview", %w[completed completed], recorded_at, log_attributes: { "duration_ms" => "130" })

    filter = Telemetry::LogFilter.new({ service: service, window: "15m", before: now.iso8601 }, now: now)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 15
    loop do
      break if Telemetry::LogMetricQuery.new.call(metric, filter).any?

      flunk "Expected numeric events in the pre-sampling input" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
      sleep 0.3
    end

    Telemetry::EvaluateLogMetric.new.call(metric, now: now)
    point = metric.points.find_by!(bucket: recorded_at.beginning_of_minute)
    assert_equal 2, point.samples
    assert_in_delta 130, point.value
    get log_metric_path(metric)
    assert_response :success
    assert_select "h1", text: "Render time"
    post log_alerts_path, params: { log_metric_id: metric.id, log_alert: { name: "Slow renders", threshold: "129.5" } }
    assert_redirected_to log_alerts_path
    alert = users(:one).log_alerts.find_by!(name: "Slow renders")
    Telemetry::EvaluateLogAlert.new.call(alert, now: now)
    assert_equal "firing", alert.reload.state
    assert_in_delta 130, alert.last_metric_value
    Telemetry::EvaluateLogAlert.new.call(alert, now: now + 5.minutes)
    assert_equal "awaiting_samples", alert.reload.state
  end

  test "paginates a pinned search without repeating events from the first page" do
    skip "Set RAILSDECK_TELEMETRY_INTEGRATION=1 with the Collector and ClickHouse running" unless ENV["RAILSDECK_TELEMETRY_INTEGRATION"] == "1"
    sign_in_as users(:one)
    service = "paging-test-#{SecureRandom.hex(5)}"
    now = Time.current
    send_release_events(service, "preview", Array.new(104) { |index| "page-event-#{index}" }, now - 1.minute)

    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 15
    filter = Telemetry::LogFilter.new({ service: service, before: now.iso8601(6) }, now: now)
    until Telemetry::Logs.new.count(filter) == 104
      flunk "Expected all pagination fixtures in storage" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
      sleep 0.3
    end

    get logs_path, params: filter.to_params
    assert_response :success
    first_page = css_select(".log-table summary").map(&:text)
    assert_equal 100, first_page.size
    next_page = css_select("a").find { |link| link.text == "Older logs" }
    assert next_page
    get next_page["href"]
    assert_response :success
    second_page = css_select(".log-table summary").map(&:text)
    assert_equal 4, second_page.size
    assert_empty first_page & second_page
  end

  private

  def send_release_events(service, version, event_names, timestamp, log_attributes: {})
    url = URI.join(ENV.fetch("OTLP_ENDPOINT", "http://127.0.0.1:4318"), "/v1/logs")
    attributes = { "service.name" => service, "service.version" => version, "deployment.environment.name" => "test" }
    records = event_names.map do |event_name|
      { eventName: event_name, timeUnixNano: (timestamp.to_r * 1_000_000_000).to_i.to_s,
        body: { stringValue: event_name },
        attributes: log_attributes.map { |key, value| { key: key, value: { stringValue: value } } } }
    end
    envelope = { resourceLogs: [
      { resource: { attributes: attributes.map { |key, value| { key: key, value: { stringValue: value } } } },
        scopeLogs: [ { logRecords: records } ] }
    ] }
    request = Net::HTTP::Post.new(url, "Authorization" => "Bearer #{ENV.fetch('OTLP_TOKEN')}", "Content-Type" => "application/json")
    request.body = JSON.generate(envelope)
    connection = Net::HTTP.new(url.host, url.port, nil)
    connection.use_ssl = url.scheme == "https"
    connection.open_timeout = 2
    connection.read_timeout = 3

    assert_kind_of Net::HTTPSuccess, connection.request(request)
  end

  def alertmanager_contains?(id)
    url = URI.join(ENV.fetch("ALERTMANAGER_URL"), "/api/v2/alerts")
    request = Net::HTTP.new(url.host, url.port, nil)
    request.open_timeout = 2
    request.read_timeout = 3
    JSON.parse(request.get(url.request_uri).body).any? { |record| record.dig("labels", "rule_id") == id.to_s }
  end

  def assert_prometheus_scrape
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 22
    loop do
      available = Metrics::Prometheus.new.targets.any? do |target|
        target.dig("metric", "job") == "otlp-metrics" && target.fetch("value").last == "1"
      end
      break if available

      flunk "Prometheus did not reach the Collector metrics exporter" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
      sleep 0.5
    end

    get metrics_path
    assert_response :success
    assert_select "td", text: "otlp-metrics"
    get metric_path("kubernetes")
    assert_response :success
    assert_select "h2", text: "Available replicas"
  end

  def wait_for_export(trace_id, filters)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 15
    loop do
      filter = Telemetry::LogFilter.new(filters)
      logs_arrived = Telemetry::Logs.new.search(filter).any? { |record| record["trace_id"] == trace_id }
      spans_arrived = Telemetry::Traces.new.find(trace_id, filter_without_log_fields(filters)).any?
      return if logs_arrived && spans_arrived

      flunk "Collector did not export the synthetic log and span" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
      sleep 0.3
    end
  end

  def filter_without_log_fields(filters)
    Telemetry::LogFilter.new(filters.slice(:service, :environment))
  end
end
