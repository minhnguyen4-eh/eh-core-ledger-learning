class CreateEhLeaveTiers < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_tiers, id: :uuid, default: 'uuid_generate_v4()' do |t|
      t.uuid :eh_leave_policy_id, null: false, index: true
      t.integer :organisation_id, null: false, index: true
      t.string :accrual_frequency, null: false
      t.decimal :accrual_amount, null: false
      t.integer :accrual_day
      t.integer :accrual_month

      t.timestamps
    end
  end
end
