require "rails_helper"

RSpec.describe EnrollmentsController, type: :controller do
  # ---------- auth stubs ----------
  def as_admin(admin)
    allow(controller).to receive(:current_admin).and_return(admin)
    allow(controller).to receive(:current_student).and_return(nil)
    allow(controller).to receive(:current_user).and_return(admin)
  end

  def as_student(student)
    allow(controller).to receive(:current_admin).and_return(nil)
    allow(controller).to receive(:current_student).and_return(student)
    allow(controller).to receive(:current_user).and_return(student)
  end

  def as_guest
    allow(controller).to receive(:current_admin).and_return(nil)
    allow(controller).to receive(:current_student).and_return(nil)
    allow(controller).to receive(:current_user).and_return(nil)
  end

  # ---------- test data ----------
  let!(:admin) { FactoryBot.create(:admin) }
  let!(:alice) { FactoryBot.create(:student) }
  let!(:bob)   { FactoryBot.create(:student) }

  # default course factory: capacity 2, waitlist 1
  let!(:course) { FactoryBot.create(:course) }

  # helper to create enrollments (no factory provided)
  def enroll!(student:, course:, status:)
    Enrollment.create!(course: course, student: student, phone_number: "919-000-0000", status: status)
  end

  # ------------------- NEW -------------------
  describe "GET #new" do
    it "redirects guest to /login (302)" do
      as_guest
      get :new, params: { course_id: course.id, mode: "confirm" }
      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
    end
  end

  # ------------------- INDEX -------------------
  describe "GET #index" do
    it "redirects guest to /login (302)" do
      as_guest
      get :index
      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
    end
  end

  # ------------------- CREATE -------------------
  describe "POST #create" do
    it "redirects guest to /login (302)" do
      as_guest
      post :create, params: { course_id: course.id, mode: "confirm" }
      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
    end

    it "student creates confirmed enrollment when seats available (303)" do
      as_student(alice)
      # capacity=2 initially free
      expect {
        post :create, params: { course_id: course.id, mode: "confirm" }
      }.to change(Enrollment, :count).by(1)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")
      en = Enrollment.order(:created_at).last
      expect(en.student_id).to eq(alice.id)
      expect(en.status).to eq("confirmed")
    end

    it "student goes to waitlist when no seats but waitlist has room (303)" do
      as_student(alice)
      # Fill capacity (2)
      enroll!(student: alice, course: course, status: "confirmed")
      enroll!(student: bob,   course: course, status: "confirmed")

      # waitlist capacity is 1 by factory; alice now tries again (but duplicate check would block)
      # Use a different student to hit waitlist
      charlie = FactoryBot.create(:student)

      as_student(charlie)
      expect {
        post :create, params: { course_id: course.id, mode: "confirm" }
      }.to change(Enrollment, :count).by(1)

      expect(response).to have_http_status(:see_other)
      en = Enrollment.order(:created_at).last
      expect(en.status).to eq("waitlisted")
    end

    it "rejects duplicate active enrollment (303 to course)" do
      as_student(alice)
      enroll!(student: alice, course: course, status: "confirmed")

      expect {
        post :create, params: { course_id: course.id, mode: "confirm" }
      }.not_to change(Enrollment, :count)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")
      expect(flash[:alert]).to match(/Already enrolled/i)
    end

    it "fails with 'No seats or waitlist available.' (303) when both are full" do
      # Make a course with no capacity and no waitlist
      full = FactoryBot.create(:course, capacity: 0, waitlist_capacity: 0)
      as_student(alice)

      expect {
        post :create, params: { course_id: full.id, mode: "confirm" }
      }.not_to change(Enrollment, :count)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{full.id}")
      expect(flash[:alert]).to match(/No seats or waitlist available/i)
    end

    it "admin can enroll on behalf of a student (303)" do
      as_admin(admin)
      expect {
        post :create, params: { course_id: course.id, mode: "confirm", student_id: alice.id }
      }.to change(Enrollment, :count).by(1)

      expect(response).to have_http_status(:see_other)
      en = Enrollment.order(:created_at).last
      expect(en.student_id).to eq(alice.id)
      expect(en.status).to eq("confirmed")
    end

    it "admin missing/invalid student_id redirects with 'Student not found.' (303)" do
      as_admin(admin)

      expect {
        post :create, params: { course_id: course.id, mode: "confirm", student_id: 999_999 }
      }.not_to change(Enrollment, :count)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")
      expect(flash[:alert]).to match(/Student not found/i)
    end
  end

  # ------------------- DESTROY -------------------
  describe "DELETE #destroy" do
    it "redirects guest to /login (302)" do
      en = enroll!(student: alice, course: course, status: "confirmed")
      as_guest
      delete :destroy, params: { id: en.id }
      expect(response).to have_http_status(:found)
      expect(response.location).to include("/login")
    end

    it "owner student can drop; promotes oldest waitlisted (303)" do
      # Set capacity: 1 to make promotion visible
      course.update!(capacity: 1, waitlist_capacity: 2)

      en_owner = enroll!(student: alice, course: course, status: "confirmed")
      # two waitlisted in order
      w1 = enroll!(student: bob, course: course, status: "waitlisted")
      sleep 0.01
      charlie = FactoryBot.create(:student)
      w2 = enroll!(student: charlie, course: course, status: "waitlisted")

      as_student(alice)
      expect {
        delete :destroy, params: { id: en_owner.id }
      }.to change { Enrollment.where(course: course, status: "dropped").count }.by(1)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")

      w1.reload
      w2.reload
      expect(w1.status).to eq("confirmed")
      expect(w2.status).to eq("waitlisted")
    end

    it "non-owner student is blocked (303 Not authorized.)" do
      en_owner = enroll!(student: alice, course: course, status: "confirmed")
      as_student(bob)

      expect {
        delete :destroy, params: { id: en_owner.id }
      }.not_to change(Enrollment, :count)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")
      expect(flash[:alert]).to match(/Not authorized/i)
    end

    it "admin can drop any enrollment without student_id param (303)" do
      en = enroll!(student: alice, course: course, status: "confirmed")
      as_admin(admin)

      expect {
        delete :destroy, params: { id: en.id }
      }.to change { Enrollment.where(status: "dropped").count }.by(1)

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")
    end

    it "admin with mismatched student_id is blocked (303 Not authorized to drop this enrollment.)" do
      en = enroll!(student: alice, course: course, status: "confirmed")
      as_admin(admin)

      expect {
        delete :destroy, params: { id: en.id, student_id: bob.id } # admin says dropping for bob, but enrollment belongs to alice
      }.not_to change { Enrollment.where(status: "dropped").count }

      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{course.id}")
      expect(flash[:alert]).to match(/Not authorized to drop this enrollment/i)
    end
  end
end
