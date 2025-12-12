# spec/controllers/courses_controller_spec.rb
require "rails_helper"
require "uri"

RSpec.describe CoursesController, type: :controller do
  def as_admin(admin)
    allow(controller).to receive(:current_admin).and_return(admin)
    allow(controller).to receive(:current_student).and_return(nil)
    allow(controller).to receive(:current_user).and_return(admin)
  end

  def as_guest
    allow(controller).to receive(:current_admin).and_return(nil)
    allow(controller).to receive(:current_student).and_return(nil)
    allow(controller).to receive(:current_user).and_return(nil)
  end

  let!(:admin) { FactoryBot.create(:admin) }
  let!(:algos) { FactoryBot.create(:course) }
  let!(:db)    { FactoryBot.create(:course, title: "Databases", instructor_name: "Prof B") }

  describe "GET #index" do
    it "renders (200)" do
      as_guest
      get :index
      expect(response).to have_http_status(:ok)
    end

    it "filters by q" do
      as_guest
      get :index, params: { q: "algo" }
      expect(response).to have_http_status(:ok)
    end

    it "filters by instructor" do
      as_guest
      get :index, params: { instructor: "Prof B" }
      expect(response).to have_http_status(:ok)
    end

    it "accepts student_id param without error" do
      student = FactoryBot.create(:student)
      as_guest
      get :index, params: { student_id: student.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET #show" do
    it "renders (200)" do
      as_guest
      get :show, params: { id: algos.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET #new" do
    it "redirects guest to root (302)" do
      as_guest
      get :new
      expect(response).to have_http_status(:found)
      expect(URI.parse(response.location).path).to eq("/")   # ⬅ change
    end

    it "renders for admin (200)" do
      as_admin(admin)
      get :new
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST #create" do
    let(:valid_attrs) do
      {
        title: "Compilers",
        instructor_name: "Prof C",
        description: "Parsing and codegen",
        schedule: "Tue/Thu 1–2:15",
        capacity: 30,
        waitlist_capacity: 10
      }
    end

    it "guest is redirected to root (302) and no course created" do
      as_guest
      expect {
        post :create, params: { course: valid_attrs }
      }.not_to change(Course, :count)
      expect(response).to have_http_status(:found)
      expect(URI.parse(response.location).path).to eq("/")   # ⬅ change
    end

    it "admin creates course and redirects to show (302)" do
      as_admin(admin)
      expect {
        post :create, params: { course: valid_attrs }
      }.to change(Course, :count).by(1)
      expect(response).to have_http_status(:found)
      new_course = Course.order(:created_at).last
      expect(response.location).to include("/courses/#{new_course.id}")
    end

    it "admin gets 422 on invalid data" do
      as_admin(admin)
      bad = valid_attrs.merge(title: nil)
      expect {
        post :create, params: { course: bad }
      }.not_to change(Course, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "GET #edit" do
    it "guest is redirected to root (302)" do
      as_guest
      get :edit, params: { id: algos.id }
      expect(response).to have_http_status(:found)
      expect(URI.parse(response.location).path).to eq("/")   # ⬅ change
    end

    it "admin renders edit (200)" do
      as_admin(admin)
      get :edit, params: { id: algos.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH #update" do
    it "guest is redirected to root (302) and no change" do
      as_guest
      patch :update, params: { id: algos.id, course: { title: "Algorithms++" } }
      expect(response).to have_http_status(:found)
      expect(URI.parse(response.location).path).to eq("/")   # ⬅ change
      algos.reload
      expect(algos.title).to eq("Algorithms")
    end

    it "admin updates and redirects with 303 to show" do
      as_admin(admin)
      patch :update, params: { id: algos.id, course: { title: "Algorithms++" } }
      expect(response).to have_http_status(:see_other)
      expect(response.location).to include("/courses/#{algos.id}")
      algos.reload
      expect(algos.title).to eq("Algorithms++")
    end

    it "admin gets 422 on invalid update" do
      as_admin(admin)
      patch :update, params: { id: algos.id, course: { capacity: -1 } }
      expect(response).to have_http_status(:unprocessable_entity)
      algos.reload
      expect(algos.capacity).to eq(2)
    end
  end

  describe "DELETE #destroy" do
    it "guest is redirected to root (302) and not destroyed" do
      as_guest
      expect {
        delete :destroy, params: { id: db.id }
      }.not_to change(Course, :count)
      expect(response).to have_http_status(:found)
      expect(URI.parse(response.location).path).to eq("/")   # ⬅ change
    end

    it "admin destroys and redirects to /courses with 303" do
      as_admin(admin)
      expect {
        delete :destroy, params: { id: db.id }
      }.to change(Course, :count).by(-1)
      expect(response).to have_http_status(:see_other)
      expect(response.location).to end_with("/courses")
    end
  end
end
