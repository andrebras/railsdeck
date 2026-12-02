module Telemetry
  class LogAlertBatch
    def initialize
      @evaluator = EvaluateLogAlert.new
      @delivery = Notifications::DeliverLogAlert.new if ENV["ALERTMANAGER_URL"].present?
    end

    def call
      LogAlert.where(enabled: true).or(LogAlert.where.not(notification_active_since: nil)).find_each do |rule|
        @evaluator.call(rule) if rule.enabled
        @delivery&.call(rule)
      end
    end
  end
end
