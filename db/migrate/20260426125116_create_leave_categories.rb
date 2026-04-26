class CreateLeaveCategories < ActiveRecord::Migration[7.2]
  def change
    create_table :leave_categories do |t|
      t.references :organisation, null: false, foreign_key: true
      t.string :name
      t.string :unit_type

    end
  end
end
