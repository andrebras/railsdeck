class LogsController < ApplicationController
  def index
    @filter = Telemetry::LogFilter.new(params)
    @deployments = Deployment.for_logs(@filter)
    @saved_views = Current.user.saved_views.order(:name, :id)
    logs = Telemetry::Logs.new
    entries = logs.search(@filter)
    @histogram = Telemetry::LogHistogram.new(@filter, logs.histogram(@filter))
    @more_results = entries.size > Telemetry::Logs::LIMIT
    @entries = entries.first(Telemetry::Logs::LIMIT)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :index, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :index, status: :service_unavailable
  end
end
