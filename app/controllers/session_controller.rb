class SessionController < ApplicationController
  before_action :redirect_if_logged_in, only: [ :new ]
  def new
  end

  def create
    username = params[:username].to_s.strip
    password = params[:password].to_s

    if (admin = Admin.find_by(username: username)) && admin.password == password
      reset_session
      session[:admin_id] = admin.id
      redirect_to dashboard_path(admin), notice: "Logged in as admin."
      return
    end

    if (student = Student.find_by(username: username)) && student.password == password
      reset_session
      session[:student_id] = student.id
      redirect_to dashboard_path, notice: "Logged in successfully."
    else
      flash.now[:alert] = "Invalid username or password"
      render :new, status: :unprocessable_entity
    end

  end

  def destroy
    reset_session
    redirect_to login_path, notice: "Logged out."
  end

  private
  def redirect_if_logged_in
    if current_user.present?
      redirect_to dashboard_path, notice: "You are already logged in."
    end
  end

end
