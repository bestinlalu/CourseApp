json.extract! student, :id, :username, :password, :name, :address, :email, :phone_number, :created_at, :updated_at
json.url student_url(student, format: :json)
