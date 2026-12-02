module Telemetry
  class LogFacets
    DIMENSIONS = {
      "service" => [ "Service", "ServiceName" ],
      "environment" => [ "Environment", LogFilter::ENVIRONMENT ],
      "event" => [ "Event name", "EventName" ],
      "version" => [ "Version", "ResourceAttributes['service.version']" ],
      "pattern" => [ "Message pattern", LogFilter::PATTERN ]
    }.freeze

    def initialize(client = Client.new)
      @client = client
    end

    def call(filter, dimension)
      field = DIMENSIONS.fetch(dimension).last
      where, bindings = filter.conditions

      @client.select(<<~SQL, bindings)
        SELECT #{field} AS facet, count() AS count
        FROM railsdeck.otel_logs
        WHERE #{where} AND notEmpty(facet)
        GROUP BY facet
        ORDER BY count DESC, facet
        LIMIT 10
      SQL
    end
  end
end
