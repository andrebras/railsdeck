# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_02_095500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "audit_events", force: :cascade do |t|
    t.bigint "actor_id"
    t.string "action", limit: 80, null: false
    t.string "resource", limit: 50, null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["created_at"], name: "index_audit_events_on_created_at"
  end

  create_table "deployments", force: :cascade do |t|
    t.string "service", limit: 200, null: false
    t.string "environment", limit: 100, null: false
    t.string "version", limit: 200, null: false
    t.string "external_id", limit: 200, null: false
    t.datetime "deployed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "stable_version", limit: 200
    t.index ["deployed_at"], name: "index_deployments_on_deployed_at"
    t.index ["service", "environment", "external_id"], name: "index_deployments_on_service_and_environment_and_external_id", unique: true
  end

  create_table "exception_resolutions", force: :cascade do |t|
    t.string "fingerprint", limit: 64, null: false
    t.datetime "resolved_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["fingerprint"], name: "index_exception_resolutions_on_fingerprint", unique: true
  end

  create_table "log_alerts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", limit: 80, null: false
    t.jsonb "filters", default: {}, null: false
    t.decimal "threshold", precision: 18, scale: 6, null: false
    t.string "state", default: "pending", null: false
    t.bigint "last_count"
    t.datetime "last_evaluated_at"
    t.datetime "firing_since"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "enabled", default: true, null: false
    t.datetime "last_delivery_at"
    t.datetime "delivery_error_at"
    t.datetime "notification_active_since"
    t.bigint "log_metric_id"
    t.float "last_metric_value"
    t.index ["log_metric_id"], name: "index_log_alerts_on_log_metric_id"
    t.index ["user_id"], name: "index_log_alerts_on_user_id"
    t.check_constraint "threshold > 0::numeric", name: "log_alerts_threshold_positive"
  end

  create_table "log_metric_points", force: :cascade do |t|
    t.bigint "log_metric_id", null: false
    t.datetime "bucket", null: false
    t.bigint "samples", null: false
    t.float "value"
    t.index ["log_metric_id", "bucket"], name: "index_log_metric_points_on_log_metric_id_and_bucket", unique: true
    t.index ["log_metric_id"], name: "index_log_metric_points_on_log_metric_id"
  end

  create_table "log_metrics", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", limit: 80, null: false
    t.jsonb "filters", default: {}, null: false
    t.string "aggregation", null: false
    t.string "value_attribute", limit: 200
    t.datetime "last_success_at"
    t.datetime "last_error_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_log_metrics_on_user_id"
  end

  create_table "release_policies", force: :cascade do |t|
    t.string "service", limit: 200, null: false
    t.string "environment", limit: 100, null: false
    t.string "success_event", limit: 200, null: false
    t.string "failure_event", limit: 200, null: false
    t.string "heartbeat_event", limit: 200, null: false
    t.integer "minimum_events", default: 20, null: false
    t.decimal "maximum_increase", precision: 5, scale: 2, default: "5.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["service", "environment"], name: "index_release_policies_on_service_and_environment", unique: true
    t.check_constraint "maximum_increase > 0::numeric AND maximum_increase <= 100::numeric", name: "release_policies_increase_percentage"
    t.check_constraint "minimum_events > 0", name: "release_policies_minimum_events_positive"
  end

  create_table "runner_jobs", force: :cascade do |t|
    t.string "repository", limit: 200, null: false
    t.bigint "external_id", null: false
    t.string "name", limit: 200, null: false
    t.string "runner", limit: 200
    t.string "conclusion", limit: 30
    t.datetime "queued_at"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["repository", "external_id"], name: "index_runner_jobs_on_repository_and_external_id", unique: true
    t.index ["updated_at"], name: "index_runner_jobs_on_updated_at"
  end

  create_table "saved_views", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", limit: 80, null: false
    t.jsonb "filters", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_saved_views_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "role", limit: 20, default: "operator", null: false
    t.string "allowed_environments", limit: 100, default: [], null: false, array: true
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.check_constraint "role::text <> 'viewer'::text OR cardinality(allowed_environments) > 0", name: "viewers_have_environment_access"
    t.check_constraint "role::text = ANY (ARRAY['operator'::character varying::text, 'viewer'::character varying::text])", name: "users_valid_role"
  end

  add_foreign_key "audit_events", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "log_alerts", "log_metrics", on_delete: :cascade
  add_foreign_key "log_alerts", "users"
  add_foreign_key "log_metric_points", "log_metrics"
  add_foreign_key "log_metrics", "users"
  add_foreign_key "saved_views", "users"
  add_foreign_key "sessions", "users"
end
