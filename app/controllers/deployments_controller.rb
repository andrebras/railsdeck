class DeploymentsController < ApplicationController
  allow_unauthenticated_access only: :create
  protect_from_forgery except: :create

  def index
    @deployments = Deployment.recent.limit(100)
  end

  def show
    @deployment = Deployment.find(params[:id])
    @policy = ReleasePolicy.find_by(service: @deployment.service, environment: @deployment.environment)
    @result = Telemetry::CheckRelease.new.call(@deployment, @policy) if @policy
  end

  def create
    expected = ENV["RAILSDECK_DEPLOY_TOKEN"]
    provided = request.authorization.to_s.delete_prefix("Bearer ")
    unless expected.present? && request.authorization.to_s.start_with?("Bearer ") &&
        ActiveSupport::SecurityUtils.secure_compare(provided, expected)
      return head :unauthorized
    end

    attributes = params.expect(deployment: %i[ service environment version stable_version external_id deployed_at ])
    identity = attributes.slice(:service, :environment, :external_id)
    deployed_at = timestamp(attributes[:deployed_at])
    deployment = Deployment.find_or_create_by!(identity) do |record|
      record.version = attributes[:version]
      record.stable_version = attributes[:stable_version]
      record.deployed_at = deployed_at || Time.current
    end

    if deployment.version != attributes[:version] || deployment.stable_version != attributes[:stable_version] || (deployed_at && deployment.deployed_at != deployed_at)
      return render json: { error: "This deployment ID is already recorded with different details." }, status: :conflict
    end

    render json: { id: deployment.id, deployed_at: deployment.deployed_at.iso8601(6) },
      status: deployment.previously_new_record? ? :created : :ok
  rescue ActiveRecord::RecordInvalid => error
    render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
  rescue ArgumentError
    render json: { error: "Enter deployed_at as a past ISO 8601 timestamp." }, status: :unprocessable_entity
  end

  private

  def timestamp(value)
    return if value.nil?

    time = Time.iso8601(value).utc.floor(6)
    raise ArgumentError if time > Time.current + 5.minutes

    time
  end
end
