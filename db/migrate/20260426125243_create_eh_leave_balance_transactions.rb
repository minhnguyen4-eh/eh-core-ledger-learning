class CreateEhLeaveBalanceTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_balance_transactions, id: :uuid, default: 'uuid_generate_v4()' do |t|
      t.integer :member_id, null: false, index: true
      t.integer :leave_category_id, null: false, index: true
      t.decimal :amount, null: false
      t.string :unit_type, null: false
      t.string :transaction_type, null: false
      t.date :effective_at, null: false
      t.string :reason
      t.boolean :deleted, default: false

      t.timestamps
    end
  end
end
