require "test_helper"

class EnvironmentAccessTest < ActionDispatch::IntegrationTest
  setup do
    @viewer = users(:one)
    @viewer.update!(role: "viewer", allowed_environments: [ "staging" ])
    sign_in_as @viewer
  end

  test "a viewer cannot access operational configuration or another environment's deployment" do
    deployment = Deployment.create!(service: "example", environment: "production", version: "abc", external_id: "one", deployed_at: Time.current)

    get metrics_path
    assert_response :forbidden
    get new_log_alert_path
    assert_response :forbidden
    get deployment_path(deployment)
    assert_response :not_found
  end

  test "scope is appended to the underlying query even when the request uses another environment" do
    filter = Telemetry::LogFilter.new({ environment: "production" }, allowed_environments: @viewer.telemetry_environments)
    sql, bindings = filter.conditions

    assert_includes sql, "IN ({allowed_environment_0:String})"
    assert_equal "staging", bindings.fetch(:allowed_environment_0)
    assert_equal "production", bindings.fetch(:environment)
  end
end
