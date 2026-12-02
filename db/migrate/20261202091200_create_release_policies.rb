class CreateReleasePolicies < ActiveRecord::Migration[8.1]
  def change
    add_column :deployments, :stable_version, :string, limit: 200
    create_table :release_policies do |table|
      table.string :service, null: false, limit: 200
      table.string :environment, null: false, limit: 100
      table.string :success_event, null: false, limit: 200
      table.string :failure_event, null: false, limit: 200
      table.string :heartbeat_event, null: false, limit: 200
      table.integer :minimum_events, null: false, default: 20
      table.decimal :maximum_increase, null: false, default: 5, precision: 5, scale: 2
      table.timestamps

      table.index %i[ service environment ], unique: true
      table.check_constraint "minimum_events > 0", name: "release_policies_minimum_events_positive"
      table.check_constraint "maximum_increase > 0 AND maximum_increase <= 100", name: "release_policies_increase_percentage"
    end
  end
end
