class CreateLeaveBalances < ActiveRecord::Migration[7.2]
  def change
    create_table :leave_balances do |t|
      t.references :member, null: false, foreign_key: true
      t.references :leave_category, null: false, foreign_key: true
      t.decimal :accrued_amount
      t.string :unit_type

    end
  end
end
