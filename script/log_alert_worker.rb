interval = 60
running = true
%w[INT TERM].each { |signal| Signal.trap(signal) { running = false } }
batch = Telemetry::LogAlertBatch.new

while running
  cycle_start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  begin
    batch.call
  rescue ActiveRecord::ConnectionNotEstablished, ActiveRecord::StatementInvalid => error
    Rails.logger.error("Log alert cycle failed (#{error.class})")
  end

  until !running || Process.clock_gettime(Process::CLOCK_MONOTONIC) >= cycle_start + interval
    sleep 1
  end
end
