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

ActiveRecord::Schema[7.2].define(version: 2026_04_26_125531) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"
  enable_extension "uuid-ossp"

  create_table "eh_leave_balance_transactions", id: :uuid, default: -> { "uuid_generate_v4()" }, force: :cascade do |t|
    t.integer "member_id", null: false
    t.integer "leave_category_id", null: false
    t.decimal "amount", null: false
    t.string "unit_type", null: false
    t.string "transaction_type", null: false
    t.date "effective_at", null: false
    t.string "reason"
    t.boolean "deleted", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "log_leave_tier_id"
    t.date "log_member_start_date"
    t.integer "log_leave_tier_accrual_day"
    t.integer "log_leave_tier_accrual_month"
    t.decimal "log_leave_tier_accrual_amount"
    t.string "log_leave_tier_accrual_frequency"
    t.index ["leave_category_id"], name: "index_eh_leave_balance_transactions_on_leave_category_id"
    t.index ["member_id"], name: "index_eh_leave_balance_transactions_on_member_id"
  end

  create_table "eh_leave_policies", id: :uuid, default: -> { "uuid_generate_v4()" }, force: :cascade do |t|
    t.integer "leave_category_id", null: false
    t.integer "organisation_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["leave_category_id"], name: "index_eh_leave_policies_on_leave_category_id"
    t.index ["organisation_id"], name: "index_eh_leave_policies_on_organisation_id"
  end

  create_table "eh_leave_policy_assignments", force: :cascade do |t|
    t.uuid "eh_leave_policy_id", null: false
    t.integer "member_id", null: false
    t.integer "organisation_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["eh_leave_policy_id"], name: "index_eh_leave_policy_assignments_on_eh_leave_policy_id"
    t.index ["member_id"], name: "index_eh_leave_policy_assignments_on_member_id"
    t.index ["organisation_id"], name: "index_eh_leave_policy_assignments_on_organisation_id"
  end

  create_table "eh_leave_tiers", id: :uuid, default: -> { "uuid_generate_v4()" }, force: :cascade do |t|
    t.uuid "eh_leave_policy_id", null: false
    t.integer "organisation_id", null: false
    t.string "accrual_frequency", null: false
    t.decimal "accrual_amount", null: false
    t.integer "accrual_day"
    t.integer "accrual_month"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["eh_leave_policy_id"], name: "index_eh_leave_tiers_on_eh_leave_policy_id"
    t.index ["organisation_id"], name: "index_eh_leave_tiers_on_organisation_id"
  end

  create_table "leave_balances", force: :cascade do |t|
    t.bigint "member_id", null: false
    t.bigint "leave_category_id", null: false
    t.decimal "accrued_amount"
    t.string "unit_type"
    t.index ["leave_category_id"], name: "index_leave_balances_on_leave_category_id"
    t.index ["member_id"], name: "index_leave_balances_on_member_id"
  end

  create_table "leave_categories", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.string "name"
    t.string "unit_type"
    t.index ["organisation_id"], name: "index_leave_categories_on_organisation_id"
  end

  create_table "members", force: :cascade do |t|
    t.bigint "organisation_id", null: false
    t.string "name"
    t.date "start_date"
    t.index ["organisation_id"], name: "index_members_on_organisation_id"
  end

  create_table "organisations", force: :cascade do |t|
    t.string "name"
  end

  add_foreign_key "leave_balances", "leave_categories"
  add_foreign_key "leave_balances", "members"
  add_foreign_key "leave_categories", "organisations"
  add_foreign_key "members", "organisations"
end
