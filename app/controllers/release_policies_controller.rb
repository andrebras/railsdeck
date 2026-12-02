class ReleasePoliciesController < ApplicationController
  before_action :require_operator

  def new
    filter = Telemetry::LogFilter.new(params)
    @policy = ReleasePolicy.new(service: filter.service, environment: filter.environment, failure_event: filter.event)
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end

  def create
    attributes = params.expect(release_policy: %i[ service environment success_event failure_event heartbeat_event minimum_events maximum_increase ])
    identity = attributes.slice(:service, :environment)
    @policy = ReleasePolicy.find_or_initialize_by(identity)
    @policy.assign_attributes(attributes)
    if save_configuration(@policy, "release_policy_saved")
      redirect_to deployments_path, notice: "Advisory release check saved.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to new_release_policy_path, alert: "This policy was changed concurrently. Review and retry.", status: :see_other
  end
end
