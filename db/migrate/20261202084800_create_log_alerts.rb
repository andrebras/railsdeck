class CreateLogAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :log_alerts do |table|
      table.references :user, null: false, foreign_key: true
      table.string :name, null: false, limit: 80
      table.jsonb :filters, null: false, default: {}
      table.integer :threshold, null: false
      table.string :state, null: false, default: "pending"
      table.bigint :last_count
      table.datetime :last_evaluated_at
      table.datetime :firing_since
      table.timestamps
    end
    add_check_constraint :log_alerts, "threshold > 0", name: "log_alerts_threshold_positive"
  end
end
