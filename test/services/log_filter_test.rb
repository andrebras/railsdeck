require "test_helper"

class LogFilterTest < ActiveSupport::TestCase
  test "binds user filters without changing the query" do
    filter = Telemetry::LogFilter.new(
      { service: "screenshot", q: "x' OR 1=1 --", attribute: "error_code", value: "browser_timeout", severity: "error" },
      now: Time.utc(2026, 12, 2, 10)
    )

    sql, bindings = filter.conditions

    assert_includes sql, "positionCaseInsensitiveUTF8(Body, {text:String})"
    assert_not_includes sql, bindings.fetch(:text)
    assert_equal 17, bindings.fetch(:severity)
    assert_equal 21, bindings.fetch(:next_severity)
    assert_equal "error_code", bindings.fetch(:attribute)
    assert_equal 900_000_000_000, bindings.fetch(:to_ns) - bindings.fetch(:from_ns)
  end

  test "rejects ambiguous attribute and unsupported time filters" do
    assert_raises(Telemetry::LogFilter::Invalid) { Telemetry::LogFilter.new({ attribute: "error_code" }) }
    assert_raises(Telemetry::LogFilter::Invalid) { Telemetry::LogFilter.new({ window: "30d" }) }
    assert_raises(Telemetry::LogFilter::Invalid) { Telemetry::LogFilter.new({ q: [ "anything" ] }) }
    assert_raises(Telemetry::LogFilter::Invalid) { Telemetry::LogFilter.new({ before: "2026-12-02" }) }
  end

  test "preserves the investigation time window in navigation" do
    now = Time.utc(2026, 12, 2, 10)
    filter = Telemetry::LogFilter.new({ q: "error", window: "1h" }, now: now)
    reopened = Telemetry::LogFilter.new(filter.to_params, now: now + 5.minutes)

    assert_equal filter.from, reopened.from
    assert_equal filter.to, reopened.to
    assert_equal "error", reopened.text
  end
end
