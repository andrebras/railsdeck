class TracesController < ApplicationController
  def show
    @trace_id = params[:id]
    raise ActiveRecord::RecordNotFound unless Telemetry::Traces::ID_PATTERN.match?(@trace_id) && @trace_id != "0" * 32

    @context = Telemetry::LogFilter.new(params.slice(:window, :before, :after, :environment))
    @origin = Telemetry::LogFilter.new(params)
    # A trace can cross services. Keep the environment and time range of the originating search.
    spans = Telemetry::Traces.new.find(@trace_id, @context)
    @span_limit_reached = spans.size > Telemetry::Traces::LIMIT
    @spans = spans.first(Telemetry::Traces::LIMIT)
    logs = Telemetry::Logs.new.related(@trace_id, @context)
    @log_limit_reached = logs.size > Telemetry::Logs::LIMIT
    @logs = logs.first(Telemetry::Logs::LIMIT)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :show, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :show, status: :service_unavailable
  end
end
