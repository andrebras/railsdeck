class CreateAuditEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |table|
      table.references :actor, foreign_key: { to_table: :users, on_delete: :nullify }
      table.string :action, null: false, limit: 80
      table.string :resource, null: false, limit: 50
      table.bigint :record_id, null: false
      table.datetime :created_at, null: false
      table.index :created_at
    end
  end
end
