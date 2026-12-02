namespace :railsdeck do
  desc "Evaluate log alerts once"
  task evaluate_log_alerts: :environment do
    evaluator = Telemetry::EvaluateLogAlert.new
    LogAlert.find_each { |alert| evaluator.call(alert) }
  end
end
