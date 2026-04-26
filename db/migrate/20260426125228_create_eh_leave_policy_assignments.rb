class CreateEhLeavePolicyAssignments < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_policy_assignments do |t|
      t.uuid :eh_leave_policy_id, null: false, index: true
      t.integer :member_id, null: false, index: true
      t.integer :organisation_id, null: false, index: true

      t.timestamps
    end
  end
end
