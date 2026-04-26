class CreateEhLeavePolicies < ActiveRecord::Migration[7.2]
  def change
    create_table :eh_leave_policies, id: :uuid, default: 'uuid_generate_v4()'  do |t|
      t.integer :leave_category_id, null: false, index: true
      t.integer :organisation_id, null: false, index: true
      t.string :name, null: false

      t.timestamps
    end
  end
end
