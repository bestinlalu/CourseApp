json.extract! enrollment, :id, :enrollment_number, :course_id, :student_id, :phone_number, :status, :created_at, :updated_at
json.url enrollment_url(enrollment, format: :json)
