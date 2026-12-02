class LogAlertsController < ApplicationController
  before_action :require_operator

  def index
    @alerts = Current.user.log_alerts.order(:name, :id)
  end

  def show
    @alert = LogAlert.find(params[:id])
  end

  def new
    configure_source
    @alert = Current.user.log_alerts.build(log_metric: @metric)
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end

  def create
    configure_source
    @alert = Current.user.log_alerts.build(params.require(:log_alert).permit(:name, :threshold))
    @alert.log_metric = @metric
    @alert.filters = @filter.to_params.except(:before, :after)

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

    alert.assign_attributes(enabled: enabled == "true", state: "pending", last_evaluated_at: nil, last_count: nil, last_metric_value: nil, firing_since: nil)
    save_configuration(alert, alert.enabled? ? "log_alert_enabled" : "log_alert_paused")
    redirect_to log_alerts_path, notice: enabled == "true" ? "Alert enabled." : "Alert paused.", status: :see_other
  end

  private

  def configure_source
    @metric = Current.user.log_metrics.find(params[:log_metric_id]) if params[:log_metric_id].present?
    @filter = Telemetry::LogFilter.new(@metric ? @metric.filters.symbolize_keys : params)
  end
end
