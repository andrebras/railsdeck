class TracesController < ApplicationController
  def show
    @trace_id = params[:id]
    raise ActiveRecord::RecordNotFound unless Telemetry::Traces::ID_PATTERN.match?(@trace_id) && @trace_id != "0" * 32

    frame = request.headers["Turbo-Frame"]
    @preview_frame = frame if /\Alog-trace-\d{1,3}\z/.match?(frame.to_s)
    @context = investigation_filter(params.slice(:window, :before, :after, :environment))
    @origin = investigation_filter(params)
    # A trace can cross services. Keep the environment and time range of the originating search.
    spans = Telemetry::Traces.new.find(@trace_id, @context)
    @span_limit_reached = spans.size > Telemetry::Traces::LIMIT
    @spans = spans.first(Telemetry::Traces::LIMIT)
    return render :preview if @preview_frame

    logs = Telemetry::Logs.new(source: params[:source].presence || "searchable", restore_id: params[:restore_id]).related(@trace_id, @context)
    @log_limit_reached = logs.size > Telemetry::Logs::LIMIT
    @logs = logs.first(Telemetry::Logs::LIMIT)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render(@preview_frame ? :preview : :show, status: :bad_request)
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render(@preview_frame ? :preview : :show, status: :service_unavailable)
  end
end
