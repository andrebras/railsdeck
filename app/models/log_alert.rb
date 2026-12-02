class LogAlert < ApplicationRecord
  belongs_to :user

  normalizes :name, with: ->(name) { name.strip }
  validates :name, presence: true, length: { maximum: 80 }
  validates :threshold, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 1_000_000_000 }
  validates :state, inclusion: { in: %w[pending healthy firing evaluation_failed] }

  def label
    state.humanize
  end
end
