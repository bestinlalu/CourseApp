require "rails_helper"

RSpec.describe "Courses", type: :request do
  describe "GET /courses" do
    let!(:c1) { create(:course, title: "Algo", instructor_name: "Prof A", capacity: 2, waitlist_capacity: 1) }
    let!(:c2) { create(:course, title: "DB",   instructor_name: "Prof B", capacity: 3, waitlist_capacity: 1) }

    it "shows all courses with capacity/waitlist info" do
      get courses_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Algo").and include("DB")
      # Adjust these strings to whatever you render:
      expect(response.body.downcase).to include("capacity").or include(c1.capacity.to_s)
      expect(response.body.downcase).to include("waitlist").or include(c1.waitlist_capacity.to_s)
    end

    it "filters by instructor via query param" do
      get courses_path, params: { instructor: "Prof A" } # adjust param name if different
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Algo")
      expect(response.body).not_to include("DB")
    end
  end
end
