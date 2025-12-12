# spec/controllers/feedbacks_controller_spec.rb
require 'rails_helper'
require 'cgi'

RSpec.describe FeedbacksController, type: :controller do
  # ---- session helpers ----
  def login_student(student)
    session[:student_id] = student.id
    session[:admin_id]   = nil
  end

  def login_admin(admin)
    session[:student_id] = nil
    session[:admin_id]   = admin.id
  end

  # Base data (matches your factories)
  let!(:course) { FactoryBot.create(:course) } # title: "Algorithms"
  let!(:alice)  { FactoryBot.create(:student, username: "alice_test") }
  let!(:bob)    { FactoryBot.create(:student, username: "bob_test") }
  let!(:admin)  { FactoryBot.create(:admin) }

  before do
    # eligibility: any non-dropped enrollment
    Enrollment.create!(course: course, student: alice, phone_number: "919-000-0001", status: "confirmed")
    Enrollment.create!(course: course, student: bob,   phone_number: "919-000-0002", status: "waitlisted")
  end

  describe "GET #index" do
    it "renders" do
      get :index
      expect(response).to have_http_status(:ok)
    end

    it "accepts filters (no crash) and renders" do
      FactoryBot.create(:feedback, course: course, student: alice, rating: 5, comment: "Great")
      get :index, params: { course_title: "algo", student_username: "alice_test" }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET #show" do
    it "renders show" do
      fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 4, comment: "Nice")
      get :show, params: { id: fb.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET #new" do
    it "redirects guest to login (303)" do
      get :new
      expect(response).to have_http_status(:see_other) # 303
      expect(response.location).to include("/login")
    end

    it "student with existing feedback for course gets redirected to edit (302)" do
      login_student(alice)
      fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 5, comment: "Old")
      get :new, params: { course_id: course.id }
      expect(response).to have_http_status(:found) # 302 default
      expect(response.location).to include("/feedbacks/#{fb.id}/edit")
    end

    it "eligible student sees new form (200) when not previously reviewed" do
      login_student(bob)
      get :new, params: { course_id: course.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST #create" do
    context "as student" do
      before { login_student(alice) }

      it "creates feedback for eligible course and redirects (303) to /feedbacks?course_title=..." do
        expect {
          post :create, params: { feedback: { course_id: course.id, rating: 5, comment: "Loved it" } }
        }.to change(Feedback, :count).by(1)
        expect(response).to have_http_status(:see_other) # 303
        expect(response.location).to include("/feedbacks")
        expect(response.location).to include("course_title=#{CGI.escape(course.title)}")
      end

      it "rejects duplicate and redirects (303) to edit" do
        fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 4, comment: "Old")
        expect {
          post :create, params: { feedback: { course_id: course.id, rating: 3, comment: "dup" } }
        }.not_to change(Feedback, :count)
        expect(response).to have_http_status(:see_other)
        expect(response.location).to include("/feedbacks/#{fb.id}/edit")
      end

      it "rejects non-eligible course and redirects (303) to /feedbacks" do
        other = FactoryBot.create(:course, title: "Databases")
        expect {
          post :create, params: { feedback: { course_id: other.id, rating: 5, comment: "Nope" } }
        }.not_to change(Feedback, :count)
        expect(response).to have_http_status(:see_other)
        expect(response.location).to include("/feedbacks")
      end
    end

    context "as admin" do
      before { login_admin(admin) }

      it "creates feedback on behalf of a student and redirects (303) to /feedbacks?course_title=..." do
        expect {
          post :create, params: { feedback: { course_id: course.id, student_id: bob.id, rating: 4, comment: "Admin set" } }
        }.to change(Feedback, :count).by(1)
        expect(response).to have_http_status(:see_other)
        expect(response.location).to include("/feedbacks")
        expect(response.location).to include("course_title=#{CGI.escape(course.title)}")
      end
    end
  end

  describe "GET #edit" do
    it "author student can access edit (200)" do
      fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 3, comment: "Old")
      login_student(alice)
      get :edit, params: { id: fb.id }
      expect(response).to have_http_status(:ok)
    end

    it "non-author student is redirected (303) to /feedbacks" do
      fb = FactoryBot.create(:feedback, course: course, student: alice)
      login_student(bob)
      get :edit, params: { id: fb.id }
      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/feedbacks")
    end

    it "admin can access edit (200)" do
      fb = FactoryBot.create(:feedback, course: course, student: alice)
      login_admin(admin)
      get :edit, params: { id: fb.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH #update" do
    it "author student updates only rating/comment (303)" do
      fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 3, comment: "Old")
      login_student(alice)
      other_course = FactoryBot.create(:course, title: "Other")
      patch :update, params: { id: fb.id, feedback: { rating: 5, comment: "New", course_id: other_course.id } }
      expect(response).to have_http_status(:see_other)
      fb.reload
      expect(fb.rating).to eq(5)
      expect(fb.comment).to eq("New")
      expect(fb.course_id).to eq(course.id)  # unchanged for student path
    end

    it "non-author student blocked (303) to /feedbacks" do
      fb = FactoryBot.create(:feedback, course: course, student: alice)
      login_student(bob)
      patch :update, params: { id: fb.id, feedback: { rating: 1 } }
      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/feedbacks")
    end

    it "admin can update any field (303)" do
      fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 3)
      login_admin(admin)
      new_student = FactoryBot.create(:student)
      patch :update, params: { id: fb.id, feedback: { rating: 4, comment: "Admin edit", student_id: new_student.id } }
      expect(response).to have_http_status(:see_other)
      fb.reload
      expect(fb.rating).to eq(4)
      expect(fb.comment).to eq("Admin edit")
      expect(fb.student_id).to eq(new_student.id)
    end
  end

  describe "DELETE #destroy" do
    it "author student can destroy (303) to /feedbacks?course_title=..." do
      fb = FactoryBot.create(:feedback, course: course, student: alice, rating: 5, comment: "Temp")
      login_student(alice)
      expect { delete :destroy, params: { id: fb.id } }.to change(Feedback, :count).by(-1)
      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/feedbacks")
      expect(response.location).to include("course_title=#{CGI.escape(course.title)}")
    end

    it "admin can destroy any (303)" do
      fb = FactoryBot.create(:feedback, course: course, student: bob)
      login_admin(admin)
      expect { delete :destroy, params: { id: fb.id } }.to change(Feedback, :count).by(-1)
      expect(response).to have_http_status(:see_other)
    end

    it "non-author student blocked (303) to /feedbacks" do
      fb = FactoryBot.create(:feedback, course: course, student: alice)
      login_student(bob)
      expect { delete :destroy, params: { id: fb.id } }.not_to change(Feedback, :count)
      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/feedbacks")
    end
  end
end
