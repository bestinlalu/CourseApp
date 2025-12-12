class CreateStudents < ActiveRecord::Migration[8.0]
  def change
    create_table :students do |t|
      t.string :username
      t.string :password
      t.string :name
      t.string :address
      t.string :email
      t.string :phone_number

      t.timestamps
    end
  end
end
