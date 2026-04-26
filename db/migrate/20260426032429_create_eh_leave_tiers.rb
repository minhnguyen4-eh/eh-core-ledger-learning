class CreateEhLeaveTiers < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_tiers do |t|
      t.references :eh_leave_policy, null: false, foreign_key: true
      t.references :organisation, null: false, foreign_key: true
      t.string :accrual_frequency
      t.decimal :accrual_amount
      t.integer :accrual_day
      t.integer :accrual_month
      t.uuid :id

      t.timestamps
    end
  end
end
