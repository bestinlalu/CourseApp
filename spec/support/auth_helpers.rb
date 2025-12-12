# this helper let the request specs log in the same way the app does
module AuthHelpers
  def login_as_student(student)
    post login_path, params: { username: student.username, password: student.password }
  end

  def login_as_admin(admin)
    post login_path, params: { username: admin.username, password: admin.password }
  end
end

RSpec.configure do |config|
  # make the helpers available in request specs
  config.include AuthHelpers, type: :request
end