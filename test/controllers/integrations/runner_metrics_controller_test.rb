require "test_helper"

class Integrations::RunnerMetricsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @values = ENV.slice("RAILSDECK_INTERNAL_METRICS_TOKEN", "RAILSDECK_GITHUB_REPOSITORIES")
    ENV["RAILSDECK_INTERNAL_METRICS_TOKEN"] = "runner-metrics-fixture"
    ENV["RAILSDECK_GITHUB_REPOSITORIES"] = "sample/repo,sample/empty"
  end

  teardown do
    %w[RAILSDECK_INTERNAL_METRICS_TOKEN RAILSDECK_GITHUB_REPOSITORIES].each { |key| ENV[key] = @values[key] }
  end

  test "exposes queued jobs only for configured repositories and requires a token" do
    now = Time.current
    RunnerJob.create!(repository: "sample/repo", external_id: 1, name: "queued", queued_at: now - 20.minutes)
    RunnerJob.create!(repository: "sample/repo", external_id: 2, name: "running", queued_at: now - 20.minutes, started_at: now)
    RunnerJob.create!(repository: "unlisted/repo", external_id: 3, name: "other", queued_at: now - 30.minutes)

    get integrations_github_actions_metrics_path
    assert_response :unauthorized

    get integrations_github_actions_metrics_path, headers: { "Authorization" => "Bearer runner-metrics-fixture" }
    assert_response :success
    assert_includes response.body, 'railsdeck_runner_queued_jobs{repository="sample/repo"} 1'
    assert_includes response.body, 'railsdeck_runner_queued_jobs{repository="sample/empty"} 0'
    assert_not_includes response.body, "unlisted/repo"
  end
end
