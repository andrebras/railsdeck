require "test_helper"

class EvaluateLogAlertTest < ActiveSupport::TestCase
  setup do
    @alert = users(:one).log_alerts.create!(name: "Render timeouts", filters: { q: "timed out" }, threshold: 2)
  end

  test "fires at the threshold and clears after recovery" do
    now = Time.current.change(usec: 0)
    evaluate(2, now)
    assert_equal "firing", @alert.reload.state
    assert_equal now, @alert.firing_since

    evaluate(1, now + 1.minute)
    assert_equal "healthy", @alert.reload.state
    assert_nil @alert.firing_since

    evaluate(5, now)
    assert_equal "healthy", @alert.reload.state
  end

  test "a store failure is visible and keeps the existing firing time" do
    now = Time.current.change(usec: 0)
    evaluate(4, now)
    unavailable = Object.new
    def unavailable.count(_filter)
      raise Telemetry::Client::Unavailable
    end

    Telemetry::EvaluateLogAlert.new(logs: unavailable).call(@alert, now: now + 1.minute)
    assert_equal "evaluation_failed", @alert.reload.state
    assert_equal now, @alert.firing_since
    assert_nil @alert.last_count
  end

  private

  def evaluate(total, now)
    logs = Object.new
    logs.define_singleton_method(:count) { |_filter| total }
    Telemetry::EvaluateLogAlert.new(logs: logs).call(@alert, now: now)
  end
end
