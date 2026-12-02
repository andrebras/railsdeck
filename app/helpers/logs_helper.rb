module LogsHelper
  def log_navigation(filter, **changes)
    filter.to_params.merge(request.query_parameters.slice("source", "restore_id", "facet", "live").symbolize_keys).merge(changes)
  end

  def surrounding_logs(filter, entry)
    time = Time.iso8601(entry.fetch("timestamp"))
    now = Time.current
    log_navigation(filter, service: entry["service"].presence, environment: entry["environment"].presence,
      severity: nil, q: nil, pattern: nil, event: nil, attribute: nil, value: nil, version: nil,
      facet: nil, live: nil, window: "5m", before: [ time + 2.minutes, now ].min.iso8601(6),
      after: [ time - 2.minutes, now - 30.days + 1.second ].max.iso8601(6))
  end
end
