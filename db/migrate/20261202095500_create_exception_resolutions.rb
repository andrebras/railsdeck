class CreateExceptionResolutions < ActiveRecord::Migration[8.1]
  def change
    create_table :exception_resolutions do |table|
      table.string :fingerprint, null: false, limit: 64
      table.datetime :resolved_at, null: false
      table.timestamps

      table.index :fingerprint, unique: true
    end
  end
end
