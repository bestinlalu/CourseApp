# spec/controllers/students_controller_spec.rb
require "rails_helper"
require "cgi"

RSpec.describe StudentsController, type: :controller do
  # ----- auth helpers -----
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

  let!(:admin) { FactoryBot.create(:admin) }
  let!(:alice) { FactoryBot.create(:student) }
  let!(:bob)   { FactoryBot.create(:student) }

  # ========== INDEX ==========
  describe "GET #index" do
    it "redirects guests to /login (302)" do
      as_guest
      get :index
      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/login")
    end

    it "renders for admin (200)" do
      as_admin(admin)
      get :index
      expect(response).to have_http_status(:ok)
    end
  end

  # ========== SHOW ==========
  describe "GET #show" do
    before do
      # avoid params.expect(:id) → set @student directly
      allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, alice) }
    end

    it "redirects guest to /login (302)" do
      as_guest
      get :show, params: { id: alice.id }
      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/login")
    end

    it "allows student to view own profile (200)" do
      as_student(alice)
      get :show, params: { id: alice.id }
      expect(response).to have_http_status(:ok)
    end

    it "blocks student from viewing another student (302 to their own page)" do
      as_student(bob)
      get :show, params: { id: alice.id }
      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/students/#{bob.id}")
    end

    it "allows admin to view any student (200)" do
      as_admin(admin)
      get :show, params: { id: alice.id }
      expect(response).to have_http_status(:ok)
    end
  end

  # ========== NEW / CREATE ==========
  describe "GET #new" do
    it "renders signup form (200) for guests" do
      as_guest
      get :new
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST #create" do
    let(:valid_attrs) do
      {
        username: "new_user_123",
        password: "secret123",
        name:     "New User",
        address:  "123 Test St",
        email:    "new_user_123@example.com",
        phone_number: "919-555-0000"
      }
    end

    it "creates student (guest signup) and redirects to /login (302)" do
      as_guest
      # stub strong params to bypass params.expect(...)
      allow(controller).to receive(:student_params).and_return(valid_attrs)

      expect {
        post :create, params: { student: valid_attrs }
      }.to change(Student, :count).by(1)

      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/login")
    end

    it "admin creates student and redirects to /students (302 or 303 depending on Rails)" do
      as_admin(admin)
      allow(controller).to receive(:student_params).and_return(valid_attrs.merge(username: "admin_made_1", email: "admin_made_1@example.com"))

      expect {
        post :create, params: { student: valid_attrs }
      }.to change(Student, :count).by(1)

      # controller redirects without explicit status => 302
      expect(response).to have_http_status(:found).or have_http_status(:see_other)
      expect(response.location).to include("/students")
    end

    it "renders 422 on validation error" do
      as_guest
      bad = valid_attrs.merge(email: "bad@")
      allow(controller).to receive(:student_params).and_return(bad)

      expect {
        post :create, params: { student: bad }
      }.not_to change(Student, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  # ========== EDIT / UPDATE ==========
  describe "GET #edit" do
    before do
      allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, alice) }
    end

    it "student can edit own profile (200)" do
      as_student(alice)
      get :edit, params: { id: alice.id }
      expect(response).to have_http_status(:ok)
    end

    it "student cannot edit another student (302 to own page)" do
      as_student(bob)
      get :edit, params: { id: alice.id }
      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/students/#{bob.id}")
    end

    it "admin can edit any student (200)" do
      as_admin(admin)
      get :edit, params: { id: alice.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH #update" do
    before do
      allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, alice) }
    end

    it "student updates own profile (303) to /students/:id" do
      as_student(alice)
      attrs = { name: "Alice New", email: "alice.new@example.com" }
      allow(controller).to receive(:student_params).and_return(attrs)

      patch :update, params: { id: alice.id, student: attrs }
      expect(response).to have_http_status(:see_other) # update uses status: :see_other
      expect(response.location).to include("/students/#{alice.id}")
      alice.reload
      expect(alice.name).to  eq("Alice New")
      expect(alice.email).to eq("alice.new@example.com")
    end

    it "admin updates any student (303) to /students" do
      as_admin(admin)
      attrs = { name: "Alice Admin Edit", email: "alice.admin@example.com" }
      allow(controller).to receive(:student_params).and_return(attrs)

      patch :update, params: { id: alice.id, student: attrs }
      expect(response).to have_http_status(:see_other) # controller sets :see_other here
      expect(response.location).to include("/students")
      alice.reload
      expect(alice.name).to  eq("Alice Admin Edit")
      expect(alice.email).to eq("alice.admin@example.com")
    end

    it "renders 422 and stays on edit when nothing changed" do
      as_student(alice)
      attrs = {
        username:     alice.username,
        password:     alice.password,
        name:         alice.name,
        address:      alice.address,
        email:        alice.email,
        phone_number: alice.phone_number
      }
      allow(controller).to receive(:student_params).and_return(attrs)

      patch :update, params: { id: alice.id, student: attrs }
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "renders 422 on invalid data" do
      as_student(alice)
      attrs = { email: "bad@" }
      allow(controller).to receive(:student_params).and_return(attrs)

      patch :update, params: { id: alice.id, student: attrs }
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "blocks student updating another student (302 to own page)" do
      allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, alice) }
      as_student(bob)
      attrs = { name: "Hacker" }
      allow(controller).to receive(:student_params).and_return(attrs)

      patch :update, params: { id: alice.id, student: attrs }
      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/students/#{bob.id}")
    end
  end

  # ========== DESTROY ==========
  describe "DELETE #destroy" do
  it "student deletes self and is redirected to /login (303)" do
  allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, alice) }
  as_student(alice)

  expect {
    delete :destroy, params: { id: alice.id }
  }.to change(Student, :count).by(-1)

  expect(response).to have_http_status(:see_other) # 303
  expect(response.location).to include("/login")
end

    it "admin deletes any student and is redirected to /students (303)" do
      allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, bob) }
      as_admin(admin)

      expect {
        delete :destroy, params: { id: bob.id }
      }.to change(Student, :count).by(-1)

      expect(response).to have_http_status(:see_other) # destroy sets :see_other for admin branch
      expect(response.location).to include("/students")
    end

    it "blocks guest (302 to /login)" do
      allow(controller).to receive(:set_student) { controller.instance_variable_set(:@student, alice) }
      as_guest

      expect {
        delete :destroy, params: { id: alice.id }
      }.not_to change(Student, :count)

      expect(response).to have_http_status(:found) # 302
      expect(response.location).to include("/login")
    end
  end
end
