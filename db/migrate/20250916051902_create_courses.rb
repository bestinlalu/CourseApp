class CreateCourses < ActiveRecord::Migration[8.0]
  def change
    create_table :courses do |t|
      t.string :title
      t.string :instructor_name
      t.text :description
      t.string :schedule
      t.integer :capacity
      t.integer :waitlist_capacity

      t.timestamps
    end
  end
end
