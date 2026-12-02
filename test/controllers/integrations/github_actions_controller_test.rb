require "test_helper"

class Integrations::GithubActionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @values = { "RAILSDECK_GITHUB_WEBHOOK_SECRET" => ENV["RAILSDECK_GITHUB_WEBHOOK_SECRET"],
                "RAILSDECK_GITHUB_REPOSITORIES" => ENV["RAILSDECK_GITHUB_REPOSITORIES"] }
    ENV["RAILSDECK_GITHUB_WEBHOOK_SECRET"] = "fixture-secret"
    ENV["RAILSDECK_GITHUB_REPOSITORIES"] = "widgets/screenshot"
    @queued = Time.utc(2026, 12, 2, 10)
    @job = { id: 12, name: "Build", created_at: @queued.iso8601 }
  end

  teardown { @values.each { |key, value| ENV[key] = value } }

  test "rejects an unsigned request" do
    assert_no_difference "RunnerJob.count" do
      post integrations_github_actions_webhook_path, params: {}, as: :json
    end
    assert_response :unauthorized
  end

  test "stores queue and run times even when events arrive out of order" do
    assert_difference "RunnerJob.count", 1 do
      deliver("completed", @job.merge(started_at: (@queued + 2.minutes).iso8601,
        completed_at: (@queued + 5.minutes).iso8601, conclusion: "success", runner_name: "test-runner"))
      assert_response :accepted
      deliver("queued", @job)
      assert_response :accepted
    end

    job = RunnerJob.find_by!(external_id: 12)
    assert_equal 120, job.queue_seconds
    assert_equal 180, job.running_seconds
    assert_equal "success", job.status
  end

  test "ignores a signed event from an unlisted repository" do
    assert_no_difference "RunnerJob.count" do
      deliver("queued", @job, repository: "widgets/other")
    end
    assert_response :accepted
  end

  private

  def deliver(action, job, repository: "widgets/screenshot")
    body = JSON.generate({ action: action, workflow_job: job, repository: { full_name: repository } })
    post integrations_github_actions_webhook_path, params: body,
      headers: { "X-Hub-Signature-256" => "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', 'fixture-secret', body)}",
        "X-GitHub-Event" => "workflow_job", "Content-Type" => "application/json" }
  end
end
