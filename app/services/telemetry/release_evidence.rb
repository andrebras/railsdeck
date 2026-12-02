module Telemetry
  class ReleaseEvidence
    def initialize(client = Client.new)
      @client = client
    end

    def call(deployment, policy, from:, to:)
      bindings = {
        service: deployment.service, environment: deployment.environment,
        canary: deployment.version, stable: deployment.stable_version,
        success: policy.success_event, failure: policy.failure_event, heartbeat: policy.heartbeat_event,
        from_ns: (from.to_r * 1_000_000_000).to_i, to_ns: (to.to_r * 1_000_000_000).to_i
      }

      @client.select(<<~SQL, bindings).index_by { |row| row.fetch("version") }
        SELECT ResourceAttributes['service.version'] AS version,
          countIf(EventName = {success:String}) AS successes,
          countIf(EventName = {failure:String}) AS failures,
          toUnixTimestamp64Nano(max(Timestamp)) AS latest_event_ns
        FROM railsdeck.otel_logs
        WHERE ServiceName = {service:String}
          AND #{LogFilter::ENVIRONMENT} = {environment:String}
          AND ResourceAttributes['service.version'] IN ({canary:String}, {stable:String})
          AND EventName IN ({success:String}, {failure:String}, {heartbeat:String})
          AND Timestamp >= fromUnixTimestamp64Nano({from_ns:Int64}, 'UTC')
          AND Timestamp < fromUnixTimestamp64Nano({to_ns:Int64}, 'UTC')
        GROUP BY version
      SQL
    end
  end
end
