class RemoveEnrollmentNumberFromEnrollments < ActiveRecord::Migration[8.0]
  def change
    remove_column :enrollments, :enrollment_number, :string
  end
end
