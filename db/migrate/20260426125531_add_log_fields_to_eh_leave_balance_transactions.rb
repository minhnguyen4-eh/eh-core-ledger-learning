class AddLogFieldsToEhLeaveBalanceTransactions < ActiveRecord::Migration[7.2]
  def change
    add_column :eh_leave_balance_transactions, :log_leave_tier_id, :string
    add_column :eh_leave_balance_transactions, :log_member_start_date, :date
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_day, :integer
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_month, :integer
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_amount, :decimal
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_frequency, :string
  end
end
