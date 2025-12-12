require "rails_helper"

RSpec.describe "Student sign up & login", type: :request do
  describe "GET /signup" do
    it "renders the sign-up form" do
      get signup_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Username").and include("Password").and include("Email")
    end
  end

  describe "POST /students (signup)" do
    it "creates account with valid data and redirects" do
      expect {
        post students_path, params: { student: attributes_for(:student) }
      }.to change(Student, :count).by(1)
      expect(response).to have_http_status(:redirect)
    end

    it "fails with invalid data and re-renders form" do
      expect {
        post students_path, params: { student: { username: "", password: "", name: "", email: "bad" } }
      }.not_to change(Student, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "POST /login" do
    let!(:student) { create(:student, password: "secret123") }

    it "logs in with valid credentials" do
      post login_path, params: { username: student.username, password: "secret123" }
      expect(response).to have_http_status(:redirect)
    end

    it "fails with bad credentials" do
      post login_path, params: { username: student.username, password: "wrong" }
      expect(response).to have_http_status(:unprocessable_entity).or have_http_status(:ok)
      expect(response.body.downcase).to include("invalid").or include("error")
    end
  end
end
