class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def investigation_filter(parameters)
    Telemetry::LogFilter.new(parameters, allowed_environments: Current.user.telemetry_environments)
  end

  def require_operator
    head :forbidden unless Current.user.operator?
  end

  def save_configuration(record, action)
    record.transaction do
      saved = record.save
      AuditEvent.record!(action, record) if saved
      saved
    end
  end
end
