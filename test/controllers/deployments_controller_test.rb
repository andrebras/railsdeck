require "test_helper"

class DeploymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @token = "fixtures-only-token"
    @previous_token = ENV["RAILSDECK_DEPLOY_TOKEN"]
    ENV["RAILSDECK_DEPLOY_TOKEN"] = @token
    @deployment = { service: "screenshot", environment: "test", version: "abc", external_id: "job-01" }
  end

  teardown do
    ENV["RAILSDECK_DEPLOY_TOKEN"] = @previous_token
  end

  test "rejects deployment events without a valid CI token" do
    assert_no_difference "Deployment.count" do
      post deployments_path, params: { deployment: @deployment }, as: :json
    end

    assert_response :unauthorized
  end

  test "a retried event produces a single deployment and rejects a conflicting version" do
    headers = { "Authorization" => "Bearer #{@token}" }

    assert_difference "Deployment.count", 1 do
      post deployments_path, params: { deployment: @deployment }, headers: headers, as: :json
      assert_response :created

      post deployments_path, params: { deployment: @deployment }, headers: headers, as: :json
      assert_response :ok

      post deployments_path, params: { deployment: @deployment.merge(version: "def") }, headers: headers, as: :json
      assert_response :conflict
    end
  end
end
