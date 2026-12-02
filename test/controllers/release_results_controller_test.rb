require "test_helper"

class ReleaseResultsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @previous_token = ENV["RAILSDECK_DEPLOY_TOKEN"]
    ENV["RAILSDECK_DEPLOY_TOKEN"] = "release-result-test-token"
    @release = Deployment.create!(service: "example", environment: "test", version: "new", deployed_at: Time.current, external_id: "result-test")
  end

  teardown { ENV["RAILSDECK_DEPLOY_TOKEN"] = @previous_token }

  test "requires a CI token" do
    get deployment_release_result_path(@release)
    assert_response :unauthorized
  end

  test "returns an advisory result for a deployment with no release policy" do
    get deployment_release_result_path(@release), headers: { "Authorization" => "Bearer release-result-test-token" }
    assert_response :success
    assert_equal({ "state" => "policy_required", "advisory" => true }, response.parsed_body)
  end
end
