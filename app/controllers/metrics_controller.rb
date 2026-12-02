class MetricsController < ApplicationController
  def index
    @targets = Metrics::Targets.new.call
  rescue Metrics::Targets::Unavailable => error
    @error = error.message.presence unless error.message == error.class.name
    @error ||= "Prometheus could not complete the query."
    render :index, status: :service_unavailable
  end
end
