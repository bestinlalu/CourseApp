json.extract! course, :id, :title, :instructor_name, :description, :schedule, :capacity, :waitlist_capacity, :created_at, :updated_at
json.url course_url(course, format: :json)
