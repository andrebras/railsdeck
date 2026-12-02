class ReleasePolicy < ApplicationRecord
  validates :service, :success_event, :failure_event, :heartbeat_event, presence: true, length: { maximum: 200 }
  validates :environment, presence: true, length: { maximum: 100 }
  validates :minimum_events, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 1_000_000 }
  validates :maximum_increase, numericality: { greater_than: 0, less_than_or_equal_to: 100 }

  validate :event_names_are_distinct

  private

  def event_names_are_distinct
    return if [ success_event, failure_event, heartbeat_event ].uniq.size == 3

    errors.add(:base, "Success, failure, and heartbeat events must have different names.")
  end
end
