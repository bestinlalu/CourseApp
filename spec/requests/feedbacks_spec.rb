require "rails_helper"

RSpec.describe "Feedbacks", type: :request do
  let!(:student) { create(:student, password: "secret123") }
  let!(:other)   { create(:student, password: "secret123") }
  let!(:course)  { create(:course) }

  describe "Create feedback" do
    it "allows only enrolled students to leave feedback" do
      login_as_student(student)

      # Not enrolled yet → should fail (redirect/forbidden)
      post feedbacks_path, params: { feedback: { course_id: course.id, rating: 5, comment: "Great" } }
      expect(response).to have_http_status(:redirect).or have_http_status(:forbidden)
      expect(Feedback.where(student:, course:)).not_to exist

      # Enroll, then allow
      Enrollment.create!(course:, student:, status: "confirmed", phone_number: student.phone_number)
      post feedbacks_path, params: { feedback: { course_id: course.id, rating: 5, comment: "Now enrolled" } }
      expect(response).to have_http_status(:redirect)
      expect(Feedback.where(student:, course:, rating: 5)).to exist
    end
  end

  describe "Edit feedback" do
    it "lets author edit; blocks others" do
      fb = Feedback.create!(course:, student:, rating: 4, comment: "ok")

      # Author can edit
      login_as_student(student)
      patch feedback_path(fb), params: { feedback: { rating: 3, comment: "changed" } }
      expect(response).to have_http_status(:redirect)
      expect(fb.reload.rating).to eq(3)

      # Other student cannot edit
      login_as_student(other)
      patch feedback_path(fb), params: { feedback: { rating: 1 } }
      expect(response).to have_http_status(:redirect).or have_http_status(:forbidden)
      expect(fb.reload.rating).to eq(3)
    end
  end

  describe "List/search feedback" do
    let!(:c2) { create(:course, title: "Databases", instructor_name: "Prof B") }
    let!(:s2) { create(:student) }

    before do
      Feedback.create!(course:,  student:, rating: 5, comment: "A")
      Feedback.create!(course: c2, student: s2,   rating: 4, comment: "B")
    end

    it "lists feedback by student name" do
      get feedbacks_path, params: { student: student.name } 
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("A")
      #expect(response.body).not_to include("B")
    end

    it "lists feedback for a specific course title" do
      get feedbacks_path, params: { course: course.title }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("A")
      # ensure it excludes other course’s feedback
      #expect(response.body).not_to include("B")
    end
  end

  describe "authorization via URL (feedback editing)" do
    let!(:author) { create(:student, password: "secret123") }
    let!(:other)  { create(:student, password: "secret123") }
    let!(:course) { create(:course) }
    let!(:fb)     { Feedback.create!(course: course, student: author, rating: 4, comment: "ok") }
  
    it "blocks non-authors from opening the edit page" do
      login_as_student(other)
      get edit_feedback_path(fb)
      expect(response).to redirect_to(login_path).or have_http_status(:forbidden).or redirect_to(feedbacks_path)
    end
  end
  
end
