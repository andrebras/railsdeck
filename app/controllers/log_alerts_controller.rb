class LogAlertsController < ApplicationController
  before_action :require_operator

  def index
    @alerts = Current.user.log_alerts.order(:name, :id)
  end

  def new
    @filter = Telemetry::LogFilter.new(params)
    @alert = Current.user.log_alerts.build
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end

  def create
    @filter = Telemetry::LogFilter.new(params)
    @alert = Current.user.log_alerts.build(
      params.require(:log_alert).permit(:name, :threshold).merge(filters: @filter.to_params.except(:before, :after))
    )

    if save_configuration(@alert, "log_alert_created")
      redirect_to log_alerts_path, notice: "Log alert created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end

  def update
    alert = Current.user.log_alerts.find(params[:id])
    enabled = params[:enabled]
    return head :bad_request unless %w[true false].include?(enabled)

    alert.assign_attributes(enabled: enabled == "true", state: "pending", last_evaluated_at: nil, last_count: nil, firing_since: nil)
    save_configuration(alert, alert.enabled? ? "log_alert_enabled" : "log_alert_paused")
    redirect_to log_alerts_path, notice: enabled == "true" ? "Alert enabled." : "Alert paused.", status: :see_other
  end
end
