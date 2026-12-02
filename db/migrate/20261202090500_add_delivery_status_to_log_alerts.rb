class AddDeliveryStatusToLogAlerts < ActiveRecord::Migration[8.1]
  def change
    add_column :log_alerts, :enabled, :boolean, null: false, default: true
    add_column :log_alerts, :last_delivery_at, :datetime
    add_column :log_alerts, :delivery_error_at, :datetime
    add_column :log_alerts, :notification_active_since, :datetime
  end
end
