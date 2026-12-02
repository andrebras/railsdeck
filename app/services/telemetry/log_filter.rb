module Telemetry
  class LogFilter
    class Invalid < StandardError; end

    WINDOWS = { "1m" => 1.minute, "5m" => 5.minutes, "15m" => 15.minutes, "1h" => 1.hour, "6h" => 6.hours, "24h" => 24.hours }.freeze
    SEVERITIES = { "trace" => 1, "debug" => 5, "info" => 9, "warn" => 13, "error" => 17, "fatal" => 21 }.freeze
    BUCKET_SECONDS = { "1m" => 2, "5m" => 10, "15m" => 30, "1h" => 120, "6h" => 720, "24h" => 2880 }.freeze
    ENVIRONMENT = <<~SQL.squish.freeze
      coalesce(nullIf(ResourceAttributes['deployment.environment.name'], ''), ResourceAttributes['deployment.environment'])
    SQL

    PATTERN = <<~'SQL'.squish.freeze
      replaceRegexpAll(
        replaceRegexpAll(
          substringUTF8(Body, 1, 150),
          '(?i)[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}|[a-f0-9]{24,}',
          '<id>'
        ),
        '[0-9]+',
        '<n>'
      )
    SQL

    attr_reader :window, :service, :environment, :severity, :text, :pattern, :event, :version, :attribute, :value, :from, :to, :allowed_environments

    def initialize(parameters, now: Time.current, allowed_environments: nil)
      @allowed_environments = allowed_environments
      @window = field(parameters, :window, 3) || "15m"
      @service = field(parameters, :service, 200)
      @environment = field(parameters, :environment, 100)
      @severity = field(parameters, :severity, 5)
      @pattern = field(parameters, :pattern, 600)
      @text = field(parameters, :q, 300)
      @version = field(parameters, :version, 200)
      @event = field(parameters, :event, 200)
      @attribute = field(parameters, :attribute, 200)
      @value = field(parameters, :value, 300)
      @to = parse_time(field(parameters, :before, 35), now)
      @from = @to - WINDOWS.fetch(@window) { raise Invalid, "Choose a supported time range." }
      @after = field(parameters, :after, 35)
      if @after
        explicit_start = parse_time(@after, now)
        raise Invalid, "Choose a start within the selected time range." unless explicit_start >= @from && explicit_start < @to

        @from = explicit_start
      end


      raise Invalid, "Choose a supported severity." if @severity && !SEVERITIES.key?(@severity)
      raise Invalid, "Enter both an attribute key and value." if @attribute.nil? != @value.nil?
    end

    def conditions
      predicates = [
        "Timestamp >= fromUnixTimestamp64Nano({from_ns:Int64}, 'UTC')",
        "Timestamp < fromUnixTimestamp64Nano({to_ns:Int64}, 'UTC')"
      ]
      bindings = {
        from_ns: (@from.to_r * 1_000_000_000).to_i,
        to_ns: (@to.to_r * 1_000_000_000).to_i
      }

      if @service
        predicates << "ServiceName = {service:String}"
        bindings[:service] = @service
      end
      if @allowed_environments
        environments = @allowed_environments.each_with_index.map do |environment, index|
          key = :"allowed_environment_#{index}"
          bindings[key] = environment
          "{#{key}:String}"
        end
        predicates << (environments.empty? ? "0" : "#{ENVIRONMENT} IN (#{environments.join(', ')})")
      end
      if @environment
        predicates << "#{ENVIRONMENT} = {environment:String}"
        bindings[:environment] = @environment
      end
      if @version
        predicates << "ResourceAttributes['service.version'] = {version:String}"
        bindings[:version] = @version
      end
      if @severity
        predicates << "SeverityNumber >= {severity:UInt8} AND SeverityNumber < {next_severity:UInt8}"
        bindings[:severity] = SEVERITIES.fetch(@severity)
        bindings[:next_severity] = bindings[:severity] + 4
      end
      if @pattern
        predicates << "#{PATTERN} = {pattern:String}"
        bindings[:pattern] = @pattern
      end
      if @text
        predicates << "positionCaseInsensitiveUTF8(Body, {text:String}) > 0"
        bindings[:text] = @text
      end
      if @event
        predicates << "EventName = {event:String}"
        bindings[:event] = @event
      end
      if @attribute
        predicates << "mapContains(LogAttributes, {attribute:String}) AND LogAttributes[{attribute:String}] = {value:String}"
        bindings[:attribute] = @attribute
        bindings[:value] = @value
      end

      [ predicates.join(" AND "), bindings ]
    end

    def bucket_seconds
      BUCKET_SECONDS.fetch(window)
    end

    def to_params
      { window: @window, service: @service, environment: @environment, severity: @severity,
        q: @text, pattern: @pattern, event: @event, version: @version, attribute: @attribute, value: @value, before: @to.iso8601(6), after: @after && @from.iso8601(6) }.compact
    end

    private

    def field(parameters, key, limit)
      value = parameters[key]
      return if value.nil?
      unless value.is_a?(String) && value.valid_encoding? && value.bytesize <= limit && !value.include?("\0")
        raise Invalid, "Invalid #{key.to_s.tr('_', ' ')} filter."
      end

      value.strip.presence
    end

    def parse_time(value, now)
      return now.utc unless value
      iso_value = case value
      when /\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}\z/ then "#{value}:00Z"
      when /\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\z/ then "#{value}Z"
      else value
      end
      time = Time.iso8601(iso_value).utc
      raise Invalid, "Choose an end time in the past." if time > now + 5.seconds
      raise Invalid, "Choose an end time within the last 30 days." if time < now - 30.days

      time
    rescue ArgumentError
      raise Invalid, "Enter a valid end time."
    end
  end
end
