class CreateRunnerJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :runner_jobs do |table|
      table.string :repository, null: false, limit: 200
      table.bigint :external_id, null: false
      table.string :name, null: false, limit: 200
      table.string :runner, limit: 200
      table.string :conclusion, limit: 30
      table.datetime :queued_at
      table.datetime :started_at
      table.datetime :completed_at
      table.timestamps

      table.index %i[ repository external_id ], unique: true
      table.index :updated_at
    end
  end
end
