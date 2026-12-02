class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :saved_views, dependent: :destroy
  has_many :log_alerts, dependent: :destroy
  has_many :log_metrics, dependent: :destroy

  validates :email_address, presence: true, length: { maximum: 254 }, format: { with: URI::MailTo::EMAIL_REGEXP }

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :role, inclusion: { in: %w[operator viewer] }
  validates :allowed_environments, presence: true, if: -> { role == "viewer" }
  validate :validate_environments

  def operator?
    role == "operator"
  end

  def telemetry_environments
    allowed_environments unless operator?
  end

  private

  def validate_environments
    unless allowed_environments.size <= 25 && allowed_environments.all? { |value| value.present? && value.bytesize <= 100 }
      errors.add(:allowed_environments, "must contain up to 25 non-empty environment names")
    end
  end
end
