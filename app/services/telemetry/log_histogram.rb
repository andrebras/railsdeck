module Telemetry
  class LogHistogram
    attr_reader :buckets, :total, :rate, :seconds

    def initialize(filter, rows)
      @seconds = filter.bucket_seconds
      start_bucket = filter.from.to_i.div(@seconds) * @seconds
      samples = rows.to_h { |row| [ row.fetch("bucket").to_i, row.fetch("count").to_i ] }
      @buckets = (start_bucket...filter.to.ceil.to_i).step(@seconds).map do |timestamp|
        [ Time.at(timestamp).utc, samples.fetch(timestamp, 0) ]
      end
      @total = @buckets.sum(&:last)
      @rate = @total / (filter.to - filter.from) * 60
    end
  end
end
