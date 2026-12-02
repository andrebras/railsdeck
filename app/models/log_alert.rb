class LogAlert < ApplicationRecord
  belongs_to :user
  belongs_to :log_metric, optional: true

  normalizes :name, with: ->(name) { name.strip }
  validates :name, presence: true, length: { maximum: 80 }
  validates :threshold, numericality: { greater_than: 0, less_than_or_equal_to: 1_000_000_000 }
  validate do
    if !log_metric_id? && threshold.present? && threshold != threshold.to_i
      errors.add(:threshold, "must be a whole number for a count alert")
    end
  end
  validate do
    errors.add(:log_metric, "must belong to the same user") if log_metric && log_metric.user_id != user_id
  end
  validates :state, inclusion: { in: %w[pending healthy firing evaluation_failed awaiting_samples] }

  def label
    state.humanize
  end
end
