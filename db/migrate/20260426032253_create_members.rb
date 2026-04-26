class CreateMembers < ActiveRecord::Migration[7.2]
  def change
    create_table :members do |t|
      t.references :organisation, null: false, foreign_key: true
      t.string :name
      t.date :start_date

    end
  end
end
