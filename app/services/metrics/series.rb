module Metrics
  class Series
    attr_reader :label, :value, :segments

    LABELS = %w[exporter namespace cl_name instance aws_distribution_id aws_instance_id].freeze

    def initialize(record, from:, to:)
      labels = record.fetch("metric")
      @label = LABELS.filter_map { |key| labels[key].presence }.join(" · ").presence || "All targets"
      points = record.fetch("values").filter_map do |timestamp, value|
        number = Float(value, exception: false)
        [ timestamp.to_f, number ] if number&.finite?
      end
      @value = points.last&.last
      max = points.map(&:last).max.to_f
      min = [ points.map(&:last).min.to_f, 0 ].min
      span = [ max - min, Float::EPSILON ].max

      @segments = points.slice_when { |a, b| b.first - a.first > 60 }.map do |group|
        group.map do |timestamp, number|
          x = 305 * (timestamp - from.to_f) / (to - from)
          y = 90 * (1 - (number - min) / span) + 5
          [ x.round(2), y.round(2) ].join(",")
        end.join(" ")
      end
    end
  end
end
