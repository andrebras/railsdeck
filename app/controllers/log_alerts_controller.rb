class LogAlertsController < ApplicationController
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
      params.require(:log_alert).permit(:name, :threshold).merge(filters: @filter.to_params.except(:before))
    )

    if @alert.save
      redirect_to log_alerts_path, notice: "Log alert created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end
end
