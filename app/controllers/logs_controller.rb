class LogsController < ApplicationController
  def index
    @source = params[:source].presence || "searchable"
    @restore_id = params[:restore_id]
    @live = @source == "searchable" && params[:live] == "1"
    @filter = investigation_filter(@live ? params.except(:before, :after) : params)
    @facet = params[:facet].presence if @source == "searchable"
    if @facet && !Telemetry::LogFacets::DIMENSIONS.key?(@facet)
      raise Telemetry::LogFilter::Invalid, "Choose a supported breakdown."
    end

    @saved_views = Current.user.saved_views.order(:name, :id)
    logs = Telemetry::Logs.new(source: @source, restore_id: @restore_id)
    entries = logs.search(@filter)
    @more_results = entries.size > Telemetry::Logs::LIMIT
    @entries = entries.first(Telemetry::Logs::LIMIT)
    unless @live
      @deployments = Deployment.for_logs(@filter)
      @histogram = Telemetry::LogHistogram.new(@filter, logs.histogram(@filter))
      @facets = Telemetry::LogFacets.new.call(@filter, @facet) if @facet
    end
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :index, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :index, status: :service_unavailable
  end
end
