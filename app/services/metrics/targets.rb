require "net/http"

module Metrics
  class Targets
    class Unavailable < StandardError; end

    def initialize(url: ENV["PROMETHEUS_URL"])
      raise Unavailable, "Prometheus is not connected." if url.blank?

      @url = URI.parse(url)
      unless %w[http https].include?(@url.scheme) && @url.host && @url.userinfo.nil?
        raise ArgumentError, "PROMETHEUS_URL must be an HTTP(S) URL without credentials."
      end

      @url.path = @url.path.chomp("/") + "/api/v1/query"
      @url.query = URI.encode_www_form(query: "up")
    end

    def call
      connection = Net::HTTP.new(@url.host, @url.port, nil)
      connection.use_ssl = @url.scheme == "https"
      connection.open_timeout = 2
      connection.read_timeout = 3
      response = connection.request(Net::HTTP::Get.new(@url))
      raise Unavailable unless response.is_a?(Net::HTTPSuccess)

      result = JSON.parse(response.body)
      raise Unavailable unless result["status"] == "success"

      result.fetch("data").fetch("result").sort_by do |row|
        row.fetch("metric").values_at("job", "instance").map(&:to_s)
      end
    rescue IOError, SystemCallError, SocketError, Timeout::Error, Net::ProtocolError,
      OpenSSL::SSL::SSLError, JSON::ParserError, KeyError
      raise Unavailable
    end
  end
end
