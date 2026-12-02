class CreateLogMetrics < ActiveRecord::Migration[8.1]
  def change
    create_table :log_metrics do |table|
      table.references :user, null: false, foreign_key: true
      table.string :name, null: false, limit: 80
      table.jsonb :filters, null: false, default: {}
      table.string :aggregation, null: false
      table.string :value_attribute, limit: 200
      table.datetime :last_success_at
      table.datetime :last_error_at
      table.timestamps
    end

    create_table :log_metric_points do |table|
      table.references :log_metric, null: false, foreign_key: true
      table.datetime :bucket, null: false
      table.bigint :samples, null: false
      table.float :value
      table.index %i[ log_metric_id bucket ], unique: true
    end
  end
end
