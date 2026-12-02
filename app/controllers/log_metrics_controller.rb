class LogMetricsController < ApplicationController
  before_action :require_operator

  def index
    @metrics = Current.user.log_metrics.order(:name, :id)
  end

  def show
    @metric = Current.user.log_metrics.find(params[:id])
    @points = @metric.points.where(bucket: 1.hour.ago..).order(:bucket).to_a
  end

  def new
    @filter = Telemetry::LogFilter.new(params)
    @metric = Current.user.log_metrics.build(aggregation: "count")
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end

  def create
    @filter = Telemetry::LogFilter.new(params)
    attributes = params.expect(log_metric: %i[ name aggregation value_attribute ])
    @metric = Current.user.log_metrics.build(attributes.merge(filters: @filter.to_params.except(:before, :after, :window)))
    if save_configuration(@metric, "log_metric_created")
      redirect_to log_metric_path(@metric), notice: "Log metric created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end
end
