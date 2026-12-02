require "test_helper"
require "open3"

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
    post log_alerts_path, params: filters.merge(log_alert: { name: "Browser timeouts", threshold: 1 })
    assert_redirected_to log_alerts_path
    alert = users(:one).log_alerts.find_by!(name: "Browser timeouts")
    Telemetry::EvaluateLogAlert.new.call(alert)
    assert_equal "firing", alert.reload.state
    get log_alerts_path
    assert_select "a", text: "Browser timeouts", count: 1
    get trace_href
    assert_response :success
    assert_select "summary", text: "RenderScreenshotJob"
    assert_select "summary", text: "Browser timed out during screenshot render"
    assert_select "a", text: "Back to logs"
  end

  private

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
