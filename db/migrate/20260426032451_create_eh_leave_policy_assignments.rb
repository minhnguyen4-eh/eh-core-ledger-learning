class CreateEhLeavePolicyAssignments < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_policy_assignments do |t|
      t.references :eh_leave_policy, null: false, foreign_key: true
      t.references :member, null: false, foreign_key: true
      t.references :organisation, null: false, foreign_key: true

      t.timestamps
    end
  end
end
