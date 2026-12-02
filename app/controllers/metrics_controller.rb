class MetricsController < ApplicationController
  before_action :require_operator

  def index
    @targets = Metrics::Prometheus.new.targets
  rescue Metrics::Prometheus::Unavailable => error
    @error = error.message.presence unless error.message == error.class.name
    @error ||= "Prometheus could not complete the query."
    render :index, status: :service_unavailable
  end

  def show
    @dashboard = Metrics::Dashboards::CATALOG.fetch(params[:id]) { raise ActiveRecord::RecordNotFound }
    @end_time = Time.current.beginning_of_minute
    @start_time = @end_time - 1.hour
    prometheus = Metrics::Prometheus.new
    @panels = @dashboard.fetch(:panels).transform_values do |query|
      series = prometheus.range(query, from: @start_time, to: @end_time)
      series.map { |row| Metrics::Series.new(row, from: @start_time, to: @end_time) }
    end
  rescue Metrics::Prometheus::Unavailable => error
    @error = error.message.presence unless error.message == error.class.name
    @error ||= "Prometheus could not complete the query."
    render :show, status: :service_unavailable
  end
end
