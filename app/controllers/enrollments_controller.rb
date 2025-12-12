class EnrollmentsController < ApplicationController
  before_action :require_student_or_admin
  before_action :set_enrollment, only: %i[ show edit update destroy ]

  # # GET /enrollments/new
  # Prepares a new Enrollment form, optionally on behalf of a student (admin use).
  def new
    @course = Course.find(params[:course_id])
    @mode = params[:mode]
    @enrollment = Enrollment.new
    @student = Student.find_by(id: params[:student_id]) if params[:student_id].present?

    # Pre-fill associations and phone number from the student profile.
    @enrollment.course = @course if @course
    @enrollment.student = (@student || current_student)
    if @enrollment.phone_number.blank?
      @enrollment.phone_number = @enrollment.student&.phone_number
    end
  end

  # GET /enrollments
  # Lists enrollments for the current user; admins may view a specific student's enrollments.
  def index
    @student = current_user
    if current_user.is_a?(Admin) && (student = Student.find_by(id: params[:student_id]))
      @enrollments = student.enrollments.includes(:course).order(created_at: :desc)
      @student = student
    else
      @enrollments = current_student.enrollments.includes(:course).order(created_at: :desc)
    end
  end

  # POST /enrollments
  # Expects: params[:course_id], params[:mode] where mode ∈ { "confirm", "waitlist" }
  def create
    course = Course.find(params[:course_id])
    mode   = params[:mode]

    # Resolve target student (admin may enroll on behalf of another student).
    student = resolve_student_for_create(course)
    return if performed? # early return if we redirected due to missing student

    # Prevent duplicate active enrollment (anything not dropped).
    if active_enrollment_exists?(course, student)
      return redirect_to course_path(course), alert: "Already enrolled or waitlisted.", status: :see_other
    end

    # Decide enrollment status from requested mode and availability.
    status = determine_enrollment_status(mode, course)
    if status.nil?
      return redirect_to course_path(course), alert: "No seats or waitlist available.", status: :see_other
    end

    # Create the enrollment (surface validation errors via bang).
    Enrollment.create!(
      course:       course,
      student:      student,
      status:       status,
      phone_number: student.try(:phone_number)
    )

    redirect_to course_path(course),
      notice: (status == "confirmed" ? "Enrolled!" : "Added to waitlist."),
      status: :see_other
  end

  # PATCH/PUT /enrollments/1
  # (Not used in the current flow, but left here for future steps.)
  def update
    if @enrollment.update(enrollment_params)
      redirect_to @enrollment, notice: "Enrollment was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /enrollments/1
  # DELETE /enrollments/1
  # Drops an enrollment; if a seat opens, promote next from waitlist.
  def destroy
    @student = Student.find_by(id: params[:student_id]) if params[:student_id].present?

    # Authorization mirrors original logic and messages.
    if admin_dropping_for_specific_student?(@student)
      unless @enrollment.student_id == @student.id
        return redirect_to course_path(@enrollment.course),
          alert:  "Not authorized to drop this enrollment.",
          status: :see_other
      end
    else
      unless dropping_self?(@enrollment) || current_admin.present?
        return redirect_to course_path(@enrollment.course),
          alert:  "Not authorized.",
          status: :see_other
      end
    end

    # Update status and promote from waitlist atomically.
    Course.transaction do
      @enrollment.update!(status: "dropped")
      @enrollment.course.promote_from_waitlist!
      @enrollment.save! # retained as in original flow
    end

    redirect_to course_path(@enrollment.course), notice: "Dropped.", status: :see_other
  end

  private

  def require_student_or_admin
    unless defined?(current_user) && (current_student || current_admin)
      redirect_to login_path, alert: "Please log in as a student." and return
    end
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_enrollment
    @enrollment = Enrollment.find(params[:id])
  end

  # Only allow a list of trusted parameters through.
  # Note: create uses top-level params (:course_id, :mode) so strong params are mainly for update.
  def enrollment_params
    params.require(:enrollment).permit(:course_id, :student_id, :phone_number, :status)
  end

  # Determines the student for creation.
  # - Admin: use params[:student_id], otherwise redirect with "Student not found."
  # - Student: use current_student.
  def resolve_student_for_create(course)
    if current_user.is_a?(Admin)
      student = Student.find_by(id: params[:student_id]) if params[:student_id].present?
      unless student
        redirect_to course_path(course), alert: "Student not found.", status: :see_other
        return nil
      end
      student
    else
      current_student
    end
  end

  # Returns true if there is a non-dropped enrollment for this student/course.
  def active_enrollment_exists?(course, student)
    course.enrollments
          .where(student_id: student.id)
          .where.not(status: "dropped")
          .exists?
  end

  # Returns "confirmed" or "waitlisted" depending on requested mode & availability; nil if neither is possible.
  def determine_enrollment_status(mode, course)
    if mode == "confirm" && course.capacity_left > 0
      "confirmed"
    elsif course.waitlist_left > 0
      "waitlisted"
    else
      nil
    end
  end

  # True if an admin is dropping on behalf of the @student passed via params.
  def admin_dropping_for_specific_student?(student_param)
    student_param.present? && current_admin.present?
  end

  # True if the current student is dropping their own enrollment.
  def dropping_self?(enrollment)
    current_student.present? && enrollment.student_id == current_student.id
  end
end
