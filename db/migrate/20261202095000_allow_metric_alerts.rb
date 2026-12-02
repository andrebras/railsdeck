class AllowMetricAlerts < ActiveRecord::Migration[8.1]
  def change
    add_reference :log_alerts, :log_metric, foreign_key: { on_delete: :cascade }
    add_column :log_alerts, :last_metric_value, :float
    reversible do |direction|
      direction.up { change_column :log_alerts, :threshold, :decimal, precision: 18, scale: 6, null: false }
      direction.down { change_column :log_alerts, :threshold, :integer, null: false }
    end
  end
end
