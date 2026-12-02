class AddEnvironmentAccess < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :role, :string, limit: 20, null: false, default: "operator"
    add_column :users, :allowed_environments, :string, limit: 100, array: true, null: false, default: []
    add_check_constraint :users, "role IN ('operator', 'viewer')", name: "users_valid_role"
    add_check_constraint :users, "role <> 'viewer' OR cardinality(allowed_environments) > 0", name: "viewers_have_environment_access"
  end
end
