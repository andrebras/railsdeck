namespace :railsdeck do
  desc "Evaluate log alerts once"
  task evaluate_log_alerts: :environment do
    Telemetry::LogAlertBatch.new.call
  end
end
