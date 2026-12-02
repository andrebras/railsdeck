class ErrorsController < ApplicationController
  before_action :require_operator, only: :resolve
  def index
    @filter = investigation_filter(params.slice(:service, :environment, :window, :before, :after))
    @groups = Telemetry::Errors.new.groups(@filter)
    @resolutions = ExceptionResolution.for_groups(@groups)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :index, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :index, status: :service_unavailable
  end

  def resolve
    payload = Rails.application.message_verifier(:exception_resolution).verified(params[:token].to_s)
    return head :bad_request unless payload

    ExceptionResolution.transaction do
      resolution = ExceptionResolution.create_or_find_by!(fingerprint: payload) do |record|
        record.resolved_at = Time.current
      end
      resolution.with_lock { resolution.update!(resolved_at: Time.current) }
      AuditEvent.record!("exception_resolved", resolution)
    end

    redirect_to errors_path(params.permit(:service, :environment, :before, :after, :window)),
      status: :see_other, notice: "Exception marked resolved."
  end
end
