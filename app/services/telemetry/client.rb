require "net/http"

module Telemetry
  class Client
    class Unavailable < StandardError; end

    def initialize(url: ENV.fetch("CLICKHOUSE_URL", "http://127.0.0.1:8123"),
                   username: ENV.fetch("CLICKHOUSE_USER", "railsdeck_reader"),
                   password: ENV["CLICKHOUSE_PASSWORD"])
      @url = URI.parse(url)
      unless %w[http https].include?(@url.scheme) && @url.host && @url.userinfo.nil?
        raise ArgumentError, "CLICKHOUSE_URL must be an HTTP(S) URL without credentials"
      end

      @username = username
      @password = password
    end

    def select(sql, bindings = {})
      url = @url.dup
      url.query = URI.encode_www_form(bindings.transform_keys { |key| "param_#{key}" })
      request = Net::HTTP::Post.new(url)
      request["X-ClickHouse-User"] = @username
      request["X-ClickHouse-Key"] = @password if @password
      request.body = "#{sql.strip} FORMAT JSON"
      connection = Net::HTTP.new(url.host, url.port, nil)
      connection.use_ssl = url.scheme == "https"
      connection.open_timeout = 2
      connection.read_timeout = 6
      connection.write_timeout = 3
      response = connection.request(request)

      unless response.is_a?(Net::HTTPSuccess)
        Rails.logger.warn("ClickHouse query failed (HTTP #{response.code})")
        raise Unavailable, "The telemetry store could not complete the query."
      end

      JSON.parse(response.body).fetch("data")
    rescue IOError, SystemCallError, SocketError, Timeout::Error, Net::ProtocolError,
      OpenSSL::SSL::SSLError, JSON::ParserError, KeyError => error
      Rails.logger.warn("ClickHouse query failed (#{error.class})")
      raise Unavailable, "The telemetry store could not complete the query."
    end
  end
end
