class AuditEventsController < ApplicationController
  before_action :require_operator

  def index
    @events = AuditEvent.includes(:actor).order(created_at: :desc, id: :desc).limit(100)
  end
end
