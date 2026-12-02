module Telemetry
  class LogAlertBatch
    def initialize
      @evaluator = EvaluateLogAlert.new
      @metric_evaluator = EvaluateLogMetric.new
      @delivery = Notifications::DeliverLogAlert.new if ENV["ALERTMANAGER_URL"].present?
    end

    def call
      LogMetric.joins(:user).where(users: { role: "operator" }).find_each { |metric| @metric_evaluator.call(metric) }
      LogAlert.where(enabled: true).or(LogAlert.where.not(notification_active_since: nil)).find_each do |rule|
        @evaluator.call(rule) if rule.enabled
        @delivery&.call(rule)
      end
    end
  end
end
