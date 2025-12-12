# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  helper_method :current_admin, :current_student, :current_user
  include CartHelper

  # Returns the currently logged-in Admin or nil
  def current_admin
    return unless session[:admin_id]
    @current_admin ||= Admin.find_by(id: session[:admin_id])
  end

  # Returns the currently logged-in Student or nil
  def current_student
    return unless session[:student_id]
    @current_student ||= Student.find_by(id: session[:student_id])
  end

  # Returns the current user (Admin preferred over Student) or nil
  def current_user
    current_admin || current_student
  end

  # Predicate: is the current user an admin?
  def admin_signed_in?
    current_admin.present? ||
      (current_user.respond_to?(:admin?) && current_user.admin?)
  end

  private
  # Before-action guard: require an admin user
  def require_admin
    unless admin_signed_in?
      redirect_to(root_path, alert: "Not authorized.") and return
    end
  end
end
