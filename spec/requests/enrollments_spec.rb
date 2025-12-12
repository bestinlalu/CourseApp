require "rails_helper"

RSpec.describe "Enrollments", type: :request do
  let!(:student) { create(:student, password: "secret123") }
  let!(:other)   { create(:student, password: "secret123") }
  let!(:course)  { create(:course, capacity: 1, waitlist_capacity: 1) }

  describe "Enroll in courses" do
    it "enrolls as confirmed if capacity available" do
      login_as_student(student)
      post enrollments_path, params: { course_id: course.id, mode: "confirm" }
      expect(response).to have_http_status(:redirect)
      expect(Enrollment.where(student:, course:, status: "confirmed")).to exist
    end

    it "enrolls as waitlisted if full but waitlist available" do
      # Fill the seat
      Enrollment.create!(course:, student: other, status: "confirmed", phone_number: other.phone_number)
      login_as_student(student)

      post enrollments_path, params: { course_id: course.id, mode: "confirm" }
      expect(response).to have_http_status(:redirect)
      expect(Enrollment.where(student:, course:, status: "waitlisted")).to exist
    end

    it "rejects when both capacity and waitlist are full" do
      Enrollment.create!(course:, student: other, status: "confirmed", phone_number: other.phone_number)
      # fill waitlist
      s3 = create(:student, password: "secret123")
      Enrollment.create!(course:, student: s3, status: "waitlisted", phone_number: s3.phone_number)

      login_as_student(student)
      post enrollments_path, params: { course_id: course.id, mode: "confirm" }
      expect(response).to have_http_status(:redirect)
      # no new enrollment for this student
      expect(Enrollment.where(student:, course:)).not_to exist
    end
  end

  describe "Drop course" do
    it "allows dropping own enrollment" do
      login_as_student(student)
      enr = Enrollment.create!(course:, student:, status: "confirmed", phone_number: student.phone_number)
      delete enrollment_path(enr)
      expect(response).to have_http_status(:redirect)
      expect(enr.reload.status).to eq("dropped")
    end

    it "does not allow dropping others' enrollment" do
      login_as_student(student)
      enr = Enrollment.create!(course:, student: other, status: "confirmed", phone_number: other.phone_number)
      delete enrollment_path(enr)
      expect(response).to have_http_status(:redirect).or have_http_status(:forbidden)
      expect(enr.reload.status).to eq("confirmed")
    end

    it "promotes from waitlist when a confirmed seat is dropped via controller" do
      enr_confirmed = Enrollment.create!(course:, student: other, status: "confirmed", phone_number: other.phone_number)
      wl           = Enrollment.create!(course:, student:, status: "waitlisted", phone_number: student.phone_number)
      login_as_student(other)
      delete enrollment_path(enr_confirmed)
      expect(wl.reload.status).to eq("confirmed")
    end
  end

  describe "Enrollment history (own only)" do
    it "shows only current student's enrollments" do
      mine  = Enrollment.create!(course:, student:, status: "confirmed", phone_number: student.phone_number)
      other_enr = Enrollment.create!(course:, student: other, status: "waitlisted", phone_number: other.phone_number)
      login_as_student(student)

      get enrollments_path(mine: 1)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(course.title)
      # assert it excludes others (depending on view):
      expect(response.body).not_to include(other.username)
    end
  end
end
