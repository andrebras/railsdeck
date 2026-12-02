class CreateDeployments < ActiveRecord::Migration[8.1]
  def change
    create_table :deployments do |table|
      table.string :service, null: false, limit: 200
      table.string :environment, null: false, limit: 100
      table.string :version, null: false, limit: 200
      table.string :external_id, null: false, limit: 200
      table.datetime :deployed_at, null: false
      table.timestamps

      table.index %i[ service environment external_id ], unique: true
      table.index :deployed_at
    end
  end
end
