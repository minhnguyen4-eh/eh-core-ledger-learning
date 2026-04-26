class AddLogFieldsToEhLeaveBalanceTransactions < ActiveRecord::Migration[7.2]
  def change
    add_column :eh_leave_balance_transactions, :log_leave_policy_id, :uuid
    add_column :eh_leave_balance_transactions, :log_leave_tier_id, :uuid
    add_column :eh_leave_balance_transactions, :log_accrual_amount, :decimal
    add_column :eh_leave_balance_transactions, :log_accrual_frequency, :string
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_day, :integer
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_month, :integer
    add_column :eh_leave_balance_transactions, :log_member_start_date, :date
    add_column :eh_leave_balance_transactions, :deleted, :boolean, default: false
  end
end
