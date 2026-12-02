class ReleaseResultsController < ActionController::API
  def show
    return head :unauthorized unless Deployments::Token.valid?(request.authorization)

    deployment = Deployment.find(params[:deployment_id])
    policy = ReleasePolicy.find_by(service: deployment.service, environment: deployment.environment)
    return render json: { state: "policy_required", advisory: true } unless policy

    result = Telemetry::CheckRelease.new.call(deployment, policy)
    render json: {
      state: result.state,
      advisory: true,
      from: result.from.iso8601(6),
      to: result.to.iso8601(6),
      canary: sample(result.canary, deployment.version),
      stable: sample(result.stable, deployment.stable_version)
    }
  end

  private

  def sample(sample, version)
    return if sample.nil?

    { version: version, outcomes: sample.total, failures: sample.failures, failure_percent: sample.error_rate }
  end
end
