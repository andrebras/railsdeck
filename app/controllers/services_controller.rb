class ServicesController < ApplicationController
  def index
    @filter = Telemetry::LogFilter.new(params.slice(:window, :before, :after))
    @services = Telemetry::Services.new.discover(@filter)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :index, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :index, status: :service_unavailable
  end

  def show
    @filter = Telemetry::LogFilter.new(params.slice(:service, :environment, :window, :before, :after))
    raise Telemetry::LogFilter::Invalid, "Choose a service." unless @filter.service

    @operations = Telemetry::Services.new.operations(@filter)
  rescue Telemetry::LogFilter::Invalid => error
    @error = error.message
    render :show, status: :bad_request
  rescue Telemetry::Client::Unavailable => error
    @error = error.message
    render :show, status: :service_unavailable
  end
end
