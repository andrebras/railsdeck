class LogMetric < ApplicationRecord
  AGGREGATIONS = { "count" => "Event count", "rate" => "Events per second", "p95" => "95th percentile" }.freeze

  belongs_to :user
  has_many :points, class_name: "LogMetricPoint", dependent: :delete_all

  normalizes :name, :value_attribute, with: ->(value) { value.strip }
  validates :name, presence: true, length: { maximum: 80 }
  validates :aggregation, inclusion: { in: AGGREGATIONS.keys }
  validates :value_attribute, presence: true, length: { maximum: 200 }, if: -> { aggregation == "p95" }
end
