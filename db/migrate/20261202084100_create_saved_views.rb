class CreateSavedViews < ActiveRecord::Migration[8.1]
  def change
    create_table :saved_views do |table|
      table.references :user, null: false, foreign_key: true
      table.string :name, null: false, limit: 80
      table.jsonb :filters, null: false, default: {}
      table.timestamps
    end
  end
end
