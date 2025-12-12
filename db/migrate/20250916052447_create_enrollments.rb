class CreateEnrollments < ActiveRecord::Migration[8.0]
  def change
    create_table :enrollments do |t|
      t.string :enrollment_number
      t.references :course, null: false, foreign_key: true
      t.references :student, null: false, foreign_key: true
      t.string :phone_number
      t.string :status

      t.timestamps
    end
  end
end
