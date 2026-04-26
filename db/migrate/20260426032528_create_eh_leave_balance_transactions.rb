class CreateEhLeaveBalanceTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_balance_transactions do |t|
      t.references :member, null: false, foreign_key: true
      t.references :leave_category, null: false, foreign_key: true
      t.decimal :amount
      t.string :unit_type
      t.string :transaction_type
      t.date :effective_at
      t.string :reason
      t.uuid :id

      t.timestamps
    end
  end
end
