json.extract! feedback, :id, :course_id, :student_id, :rating, :comment, :created_at, :updated_at
json.url feedback_url(feedback, format: :json)
