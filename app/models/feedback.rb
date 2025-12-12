class Feedback < ApplicationRecord
  belongs_to :course
  belongs_to :student

  validates :course, :student, :comment, presence: true
  validates :rating, numericality: { only_integer: true, in: 1..5 }

  validates :student_id, uniqueness: {
    scope: :course_id,
    message: "You already submitted feedback for this course. You can edit your existing feedback."
  }
end
