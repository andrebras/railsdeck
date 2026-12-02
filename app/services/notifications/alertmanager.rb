require "net/http"

module Notifications
  class Alertmanager
    class Unavailable < StandardError; end

    def initialize(url: ENV.fetch("ALERTMANAGER_URL"), public_url: ENV["RAILSDECK_PUBLIC_URL"])
      @endpoint = http_url(url)
      @endpoint.path = @endpoint.path.chomp("/") + "/api/v2/alerts"
      @public_url = http_url(public_url) if public_url.present?
    end

    def publish(rule, starts_at:, ends_at:)
      alert = {
        labels: { alertname: "RailsDeckLogAlert", rule_id: rule.id.to_s,
                  service: rule.filters.fetch("service", "all"),
                  environment: rule.filters.fetch("environment", "all") },
        annotations: { summary: rule.name,
                       description: notification_details(rule) },
        startsAt: starts_at.utc.iso8601(6),
        endsAt: ends_at.utc.iso8601(6)
      }
      alert[:generatorURL] = investigation_url(rule) if @public_url

      request = Net::HTTP::Post.new(@endpoint, "Content-Type" => "application/json")
      request.body = JSON.generate([ alert ])
      connection = Net::HTTP.new(@endpoint.host, @endpoint.port, nil)
      connection.use_ssl = @endpoint.scheme == "https"
      connection.open_timeout = 2
      connection.read_timeout = 3
      connection.write_timeout = 3
      raise Unavailable unless connection.request(request).is_a?(Net::HTTPSuccess)
    rescue IOError, SystemCallError, SocketError, Timeout::Error, Net::ProtocolError, OpenSSL::SSL::SSLError
      raise Unavailable
    end

    private

    def http_url(value)
      uri = URI.parse(value)
      unless %w[http https].include?(uri.scheme) && uri.host.present? && uri.userinfo.nil? &&
          uri.query.nil? && uri.fragment.nil?
        raise ArgumentError, "Alertmanager and public URLs must be HTTP(S) URLs without credentials, queries, or fragments."
      end

      uri
    end

    def notification_details(rule)
      if rule.log_metric_id
        "#{rule.log_metric.name}: #{rule.last_metric_value || 'no recent sample'} (threshold #{rule.threshold.to_s('F')})"
      else
        "#{rule.last_count || 'Unknown number of'} matching searchable logs (threshold #{rule.threshold.to_s('F')})"
      end
    end

    def investigation_url(rule)
      url = @public_url.dup
      url.path = url.path.chomp("/") + "/log_alerts/#{rule.id}"
      url.to_s
    end
  end
end
