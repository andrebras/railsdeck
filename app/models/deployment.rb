class Deployment < ApplicationRecord
  validates :service, :version, :external_id, presence: true, length: { maximum: 200 }
  validates :environment, presence: true, length: { maximum: 100 }
  validates :stable_version, length: { maximum: 200 }, allow_nil: true
  validate { errors.add(:stable_version, "must differ from the deployed version") if stable_version.present? && stable_version == version }
  validates :deployed_at, presence: true

  scope :recent, -> { order(deployed_at: :desc, id: :desc) }

  def self.for_logs(filter)
    scope = recent.where(deployed_at: filter.from...filter.to)
    scope = scope.where(environment: filter.allowed_environments) if filter.allowed_environments
    scope = scope.where(service: filter.service) if filter.service
    scope = scope.where(environment: filter.environment) if filter.environment
    scope = scope.where(version: filter.version) if filter.version
    scope.limit(10)
  end

  def self.visible_to(user)
    user.operator? ? all : where(environment: user.telemetry_environments)
  end
end
