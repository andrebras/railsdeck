class ErrorsController < ApplicationController
  def index
    @filter = Telemetry::LogFilter.new(params.slice(:service, :environment, :window, :before, :after))
    @groups = Telemetry::Errors.new.groups(@filter)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :index, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :index, status: :service_unavailable
  end
end
