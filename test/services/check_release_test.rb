require "test_helper"

class CheckReleaseTest < ActiveSupport::TestCase
  setup do
    @now = Time.utc(2026, 12, 2, 10)
    @policy = ReleasePolicy.new(minimum_events: 20, maximum_increase: 5)
    @deployment = Deployment.new(version: "canary", stable_version: "stable", deployed_at: @now - 5.minutes)
  end

  test "a surge in failures against a stable version is a regression" do
    result = evaluate(canary: row(successes: 22, failures: 8), stable: row(successes: 29, failures: 1))

    assert_equal :regression, result.state
    assert_equal @deployment.deployed_at, result.from
    assert_equal 30, result.canary.total
    assert_equal @now - 30.seconds, result.to
  end

  test "low traffic and missing telemetry are separate" do
    stable = row(successes: 30, failures: 0)

    assert_equal :waiting_for_data, evaluate(canary: row(successes: 0, failures: 0), stable: stable).state
    assert_equal :telemetry_missing, evaluate(stable: stable).state
    assert_equal :telemetry_missing, evaluate(canary: row(successes: 45, failures: 0, seen_at: @now - 4.minutes), stable: stable).state
  end

  test "a check without a stable baseline cannot return healthy" do
    @deployment.stable_version = nil

    assert_equal :baseline_required, evaluate({}).state
  end

  private

  def evaluate(rows)
    evidence = Object.new
    evidence.define_singleton_method(:call) { |*, **| rows.stringify_keys }
    Telemetry::CheckRelease.new(evidence: evidence).call(@deployment, @policy, now: @now)
  end

  def row(successes:, failures:, seen_at: @now - 1.minute)
    { "successes" => successes, "failures" => failures, "latest_event_ns" => (seen_at.to_r * 1_000_000_000).to_i }
  end
end
