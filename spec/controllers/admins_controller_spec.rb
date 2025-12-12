# spec/controllers/admins_controller_spec.rb
require "rails_helper"

RSpec.describe AdminsController, type: :controller do
  # bypass auth to focus on controller behavior
  before do
    allow(controller).to receive(:require_admin).and_return(true)
  end

  let!(:admin) do
    FactoryBot.create(
      :admin,
      username: "root",
      password: "topsecret",
      name:     "Root",
      email:    "root@example.com"
    )
  end

  describe "GET #index" do
    it "renders success" do
      get :index
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET #show" do
    it "renders success and finds the record" do
      get :show, params: { id: admin.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "GET #edit" do
    it "renders success" do
      get :edit, params: { id: admin.id }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "PATCH #update" do
    it "updates allowed attributes (name/email) and redirects with 303 to the show page" do
      patch :update, params: { id: admin.id, admin: { name: "New Name", email: "new@example.com" } }
      expect(response).to have_http_status(:see_other) # 303
      expect(response.location).to include("/admins/#{admin.id}")
      admin.reload
      expect(admin.name).to  eq("New Name")
      expect(admin.email).to eq("new@example.com")
    end

    it "ignores username/password (not permitted) and still redirects 303" do
      patch :update, params: {
        id: admin.id,
        admin: { username: "hacker", password: "newpass", name: "Keeps Name", email: "keep@example.com" }
      }
      expect(response).to have_http_status(:see_other)
      admin.reload
      # unchanged because admin_params only permits :name, :email
      expect(admin.username).to eq("root")
      expect(admin.password).to eq("topsecret")
      expect(admin.name).to eq("Keeps Name")
      expect(admin.email).to eq("keep@example.com")
    end

    it "renders 422 on invalid email" do
      patch :update, params: { id: admin.id, admin: { email: "bad@" } }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "DELETE #destroy" do
    it "destroys and redirects to /admins with 303" do
      expect {
        delete :destroy, params: { id: admin.id }
      }.to change(Admin, :count).by(-1)
      expect(response).to have_http_status(:see_other)
      expect(response.location).to end_with("/admins")
    end
  end
end
