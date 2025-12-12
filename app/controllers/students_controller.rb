class StudentsController < ApplicationController
  before_action :set_student, only: %i[ show edit update destroy ]
  before_action :require_student_or_admin, only: [ :show ]
  before_action :require_admin, only: [ :index ]
  before_action :authorize_student_access!, only: %i[ show edit update destroy ] # to block ID-hopping(by changing url)

  # GET /students or /students.json
  def index
    @q = params[:q]
    @course_id = params[:course_id]
    @students = Student.all

    if @course_id.present?
      @enrolled_student_ids = Enrollment.where(course_id: @course_id)
                                        .where.not(status: "dropped")
                                        .pluck(:student_id)
      @students = Student.where(id: @enrolled_student_ids)
    end
    @students = @students.where(username: @q) if @q.present?
    @students = @students.order(created_at: :desc).page(params[:page]).per(6)

  end

  # GET /students/1 or /students/1.json
  def show
    begin
      @student = Student.find(params[:id])
      @from_admin = current_user.is_a?(Admin)
    rescue => e
      Rails.logger.error "Error fetching student: #{e.message}"
    end
  end

  # GET /students/new
  def new
    @student = Student.new
  end

  # GET /students/1/edit
  def edit
  end

  # POST /students or /students.json
  def create
    @student = Student.new(student_params)

    respond_to do |format|
      if @student.save
        if current_user.is_a?(Admin)
          format.html { redirect_to students_path, notice: "Student created successfully by Admin." }
        else
          format.html do
            redirect_to login_path,
            notice: "Account created."
          end
        end
        format.json { render :show, status: :created, location: @student }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @student.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /students/1 or /students/1.json
  def update
    @student.assign_attributes(student_params)

    if @student.changes.except("updated_at").present?
      if @student.save
        target = current_admin ? students_path : student_path(@student)

        respond_to do |format|
          format.html { redirect_to target, notice: "Profile was successfully updated.", status: :see_other }
          format.json { render :show, status: :ok, location: @student }
        end
      else
        respond_to do |format|
          format.html { render :edit, status: :unprocessable_entity }
          format.json { render json: @student.errors, status: :unprocessable_entity }
        end
      end
    else
      # No changes - stay on the edit page and show a message
      respond_to do |format|
        format.html do
          flash.now[:alert] = "Nothing is updated. Please make changes to the current profile, or directly return to the student list."
          render :edit, status: :unprocessable_entity
        end
        format.json { head :not_modified }
      end
    end
  end

  # DELETE /students/1 or /students/1.json
  def destroy
    # @student.update_course_capacities_before_dropping
    @student.destroy!

    respond_to do |format|
      if current_user.is_a?(Admin)
        format.html { redirect_to students_path, notice: "Student was successfully deleted.", status: :see_other }
        format.json { head :no_content }
      else
        format.html { redirect_to login_path, notice: "Student was successfully destroyed.", status: :see_other }
        format.json { head :no_content }
      end
    end
  end

  private
    def require_student_or_admin
      # If there's no current student in the session, bounce them to /login
      redirect_to login_path, alert: "Account not found. Please create an account." unless current_student || current_admin
    end

    def require_admin
      # If there's no current student in the session, bounce them to /login
      redirect_to login_path, alert: "Account not found. Please create an account." unless current_admin
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_student
      begin
        @student = Student.find(params.expect(:id))
      rescue => e
        Rails.logger.error "Error fetching student: #{e.message}"
        redirect_to student_path(current_student), alert: "Unauthorized" and return
      end
    end

    def authorize_student_access!
      # Allow if admin, or the logged-in student is the owner
      if @student.nil?
        redirect_to login_path, alert: "Please log in." and return
      end
      allowed = current_admin || (current_student && current_student.id == @student.id)
      return if allowed

      respond_to do |format|
        format.html do
          # If a student tried to access someone else, send them to their own page
          if current_student
            redirect_to student_path(current_student), alert: "Not authorized to access that profile."
          else
            redirect_to login_path, alert: "Please log in."
          end
        end
        format.json { head :forbidden }
      end
    end

    # Only allow a list of trusted parameters through.
    def student_params
      params.require(:student)
            .permit(:username, :password, :password_confirmation, :name, :address, :email, :phone_number)
    end
end
