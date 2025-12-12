require "rails_helper"

RSpec.describe "StudentsController", type: :request do
  let(:student)       { create(:student, password: "secret123") }
  let(:other_student) { create(:student, password: "secret123") }
  let(:admin)         { create(:admin,   password: "changeme123") }

  describe "GET /students (index)" do
    it "requires admin" do
      login_as_student(student)
      get students_path
      # require_admin might redirect to login or dashboard; allow either
      expect(response).to have_http_status(:redirect)
    end

    it "allows admin and shows list" do
      login_as_admin(admin)
      get students_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Student List").or include(student.username)
    end
  end

  describe "GET /students/:id (show)" do
    it "allows owner to see own profile" do
      login_as_student(student)
      get student_path(student)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(student.username)
    end

    it "blocks students from seeing others' profiles" do
      login_as_student(student)
      get student_path(other_student)
      expect(response).to redirect_to(student_path(student))
      follow_redirect!
      expect(response.body).to match(/Not authorized/i)
    end

    it "allows admin to see any profile" do
      login_as_admin(admin)
      get student_path(other_student)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET /dashboard" do
    it "requires login" do
      get dashboard_path
      expect(response).to redirect_to(login_path)
    end

    it "renders current student's show" do
      login_as_student(student)
      get dashboard_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(student.name)
    end
  end

  describe "POST /students (signup/create)" do
    it "lets a new student sign up without being logged in" do
      expect {
        post students_path, params: { student: attributes_for(:student) }
      }.to change(Student, :count).by(1)
      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to match(/Account created|Student was successfully created/i)
    end

    it "allows admin to create a student and redirects to /students" do
      login_as_admin(admin)
      expect {
        post students_path, params: { student: attributes_for(:student) }
      }.to change(Student, :count).by(1)
      expect(response).to redirect_to(students_path)
    end
  end

  describe "PATCH /students/:id (update)" do
    it "updates when there are changes and redirects (self)" do
      login_as_student(student)
      patch student_path(student), params: { student: { name: "New Name" } }
      expect(response).to redirect_to(student_path(student))
      expect(student.reload.name).to eq("New Name")
    end

    it "does not allow changing :id" do
      login_as_student(student)
      original_id = student.id
      patch student_path(student), params: { student: { id: original_id + 1, name: "X" } }
      expect(student.reload.id).to eq(original_id)
    end

    it "stays on edit with 'Nothing is updated' when no change" do
      login_as_student(student)
      patch student_path(student), params: { student: { name: student.name } }
      expect(response).to have_http_status(:unprocessable_entity).or have_http_status(:ok)
      expect(response.body).to match(/Nothing is updated/i)
    end

    it "admin update redirects to /students" do
      login_as_admin(admin)
      patch student_path(student), params: { student: { name: "Admin Edit" } }
      expect(response).to redirect_to(students_path)
      expect(student.reload.name).to eq("Admin Edit")
    end

    it "blocks updating someone else (student)" do
      login_as_student(student)
      patch student_path(other_student), params: { student: { name: "Hack" } }
      expect(response).to redirect_to(student_path(student))
      expect(other_student.reload.name).not_to eq("Hack")
    end
  end

  describe "DELETE /students/:id (destroy)" do
    it "allows a student to delete their own account and signs them out" do
      login_as_student(student)
      expect {
        delete student_path(student)
      }.to change(Student, :count).by(-1)
      expect(response).to redirect_to(login_path)
    end

    it "prevents a student from deleting another student" do
      login_as_student(student)
      other_student # force creation now
      expect {
        delete student_path(other_student)
      }.not_to change(Student, :count)
      expect(response).to redirect_to(student_path(student)).or have_http_status(:forbidden)
    end

    it "allows admin to delete any student and redirects to index" do
      s = create(:student)
      login_as_admin(admin)
      expect {
        delete student_path(s)
      }.to change(Student, :count).by(-1)
      expect(response).to redirect_to(students_path)
    end
  end
end

RSpec.describe "Students", type: :request do
  let!(:student)       { create(:student, password: "secret123") }
  let!(:other_student) { create(:student, password: "secret123") }

  describe "Edit own profile" do
    it "updates allowed fields" do
      login_as_student(student)
      patch student_path(student), params: { student: { name: "New Name" } }
      expect(response).to have_http_status(:redirect)
      expect(student.reload.name).to eq("New Name")
    end

    it "does NOT allow changing ID" do
      login_as_student(student)
      original_id = student.id
      patch student_path(student), params: { student: { id: original_id + 1, name: "X" } }
      expect(student.reload.id).to eq(original_id)
    end

    it "cannot edit another student's profile" do
      login_as_student(student)
      patch student_path(other_student), params: { student: { name: "Hack" } }
      expect(response).to have_http_status(:redirect)
      expect(other_student.reload.name).not_to eq("Hack")
    end
  end

  describe "Delete own account" do
    it "deletes self" do
      login_as_student(student)
      expect {
        delete student_path(student)
      }.to change(Student, :count).by(-1)
      expect(response).to have_http_status(:redirect)
    end

    it "cannot delete another student" do
      login_as_student(student)
      expect {
        delete student_path(other_student)
      }.not_to change(Student, :count)
      expect(response).to have_http_status(:redirect).or have_http_status(:forbidden)
    end
  end

  describe "authorization via URL (students)" do
    let!(:me)     { create(:student, password: "secret123") }
    let!(:other)  { create(:student, password: "secret123") }
  
    it "blocks visiting another student's show page by URL" do
      login_as_student(me)
      get student_path(other)
      expect(response).to redirect_to(student_path(me)).or redirect_to(login_path)
    end
  
    it "blocks visiting another student's edit page by URL" do
      login_as_student(me)
      get edit_student_path(other)
      expect(response).to redirect_to(student_path(me)).or have_http_status(:forbidden)
    end
  end

  describe "homepage links" do
    let!(:me)     { create(:student, password: "secret123", username: "me_user") }
    let!(:other)  { create(:student, password: "secret123", username: "other_user") }
    let!(:course) { create(:course) }
  
    before do
      Feedback.create!(course: course, student: me,    rating: 5, comment: "mine")
      Feedback.create!(course: course, student: other, rating: 3, comment: "not mine")
    end
  
    it "shows a 'feedbacks' link and the link works" do
      login_as_student(me)
      expect(response).to redirect_to(dashboard_path)

      # Land on the dashboard and check the UI
      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to match(/View feedbacks/i)  # or /My feedbacks/i depending on your copy

      # Use the link target — filter by current student's username
      get feedbacks_path, params: { student: me.username }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("mine")
      #expect(response.body).not_to include("not mine")
    end
  end
  
  
end
