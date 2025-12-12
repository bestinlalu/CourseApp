class DashboardController < ApplicationController
  # Guard: any authenticated user (student or admin) may view the dashboard
  before_action :require_login

  # GET /dashboard
  def show
    @students_count = Student.count
    @enrollments_today = Enrollment.where("created_at >= ?", Date.today).count
    @courses_count = Course.count
    @recent_signups = Student.order(created_at: :desc).limit(5)
  end

  private
  # Guard: requires a logged-in user (student or admin)
  def require_login
    redirect_to login_path, alert: "Please log in." unless current_student || current_admin
  end
end
