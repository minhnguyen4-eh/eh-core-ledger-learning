class CreateEhLeavePolicies < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_policies do |t|
      t.references :leave_category, null: false, foreign_key: true
      t.references :organisation, null: false, foreign_key: true
      t.string :name
      t.uuid :id

      t.timestamps
    end
  end
end
