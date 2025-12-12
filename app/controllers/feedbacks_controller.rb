# app/controllers/feedbacks_controller.rb
class FeedbacksController < ApplicationController
  before_action :set_feedback, only: %i[show edit update destroy]
  before_action :require_login_for_write, only: %i[new create edit update destroy]
  before_action :require_owner_or_admin, only: %i[edit update destroy]
  before_action :set_eligible_courses_for_student, only: %i[new create edit]
  before_action :prepare_filter_options, only: :index

  # GET /feedbacks (filters omitted here for brevity; keep yours if already added)
  def index
    parse_filter_params

    scope = base_feedback_scope
    scope = filter_by_course_title(scope, @course_title)           if @course_title.present?
    scope = filter_by_student_username(scope, @student_username)   if @student_username.present?

    @feedbacks = scope
    @selected_student_name = @username_to_name[@student_username]
  end


  # GET /feedbacks/1
  def show
    @feedback = Feedback.find(params[:id])
  end

  # GET /feedbacks/new
  # Builds a new Feedback. For students:
  # If feedback already exists for that course, redirects to edit.
  def new
  @feedback = Feedback.new
  if student_user?
    # preselect if passed AND eligible
    if params[:course_id].present?
      cid = params[:course_id].to_i
      if @eligible_course_ids.include?(cid)
        # 👇 If they already have feedback for this course, send to edit
        if (existing = Feedback.find_by(course_id: cid, student_id: current_student.id))
          return redirect_to edit_feedback_path(existing),
                 alert: "You already provided feedback for this course. You can edit it here."
        end
        @feedback.course_id = cid
      end
    end
  end
  end

  # POST /feedbacks
  def create
    if admin_user?
      @feedback = Feedback.new(admin_feedback_params)

      # Admin: student must be enrolled (confirmed) in the course to allow feedback.
      unless Enrollment.exists?(student_id: @feedback.student_id, course_id: @feedback.course_id, status: "confirmed")
        return redirect_back fallback_location: feedbacks_path,
                             alert: "Student must be enrolled to write a feedback.",
                             status: :see_other
      end
    else
      @feedback = Feedback.new(student_feedback_params)

      # Student: course must be one of their confirmed enrollments.
      unless @eligible_course_ids.include?(@feedback.course_id)
        return redirect_back fallback_location: feedbacks_path,
                             alert: "You can only review courses you are enrolled in.",
                             status: :see_other
      end

    # 👇 If they already have feedback, route to edit
    if (existing = Feedback.find_by(course_id: @feedback.course_id, student_id: current_student.id))
      return redirect_to edit_feedback_path(existing),
             alert: "Feedback is already provided for this course. You can edit it here.",
             status: :see_other
    end

    @feedback.student = current_student
    end

  if @feedback.save
    redirect_to feedbacks_path(course_title: @feedback.course.title),
      notice: "Feedback submitted.", status: :see_other
  else
    # If uniqueness failed, redirect to edit the existing feedback (message preserved).
    if @feedback.errors.added?(:student_id, :taken, scope: :course_id)
      if (existing = Feedback.find_by(course_id: @feedback.course_id, student_id: @feedback.student_id))
        return redirect_to edit_feedback_path(existing),
               alert: "You already provided feedback for this course. You can edit it here.",
               status: :see_other
      end
    end

    # Rebuild eligible list for students when re-rendering.
    set_eligible_courses_for_student if student_user?
    render :new, status: :unprocessable_entity
  end
  end

  # GET /feedbacks/1/edit
  def edit
    # Students can edit only rating/comment; we don’t show a course selector to them.
    # Admins will see full form.
  end

  # PATCH/PUT /feedbacks/1
  def update
    if admin_user?
      ok = @feedback.update(admin_feedback_params)
    else
      # Student: **only** rating/comment; cannot change course or student
      ok = @feedback.update(student_update_params)
    end

    if ok
      redirect_to feedbacks_path(course_title: @feedback.course.title), notice: "Feedback updated.", status: :see_other
    else
      # rebuild eligible list for re-render (for admin this is harmless)
      set_eligible_courses_for_student if student_user?
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /feedbacks/1
  def destroy
    title = @feedback.course.title
    @feedback.destroy
    redirect_to feedbacks_path(course_title: title), notice: "Feedback deleted.", status: :see_other
  end

  private

  # Loads @feedback by id for member actions.
  def set_feedback
    @feedback = Feedback.find(params[:id])
  end

  # Prepares select options for filters and maps usernames → names for display.
  def prepare_filter_options
    @course_title_options = Course.order(:title).pluck(:title)
    @student_options      = Student.order(:name).pluck(:name, :username) # => [[name, username], ...]
    @username_to_name     = @student_options.to_h { |name, uname| [ uname, name ] }
  end

  # Builds eligible courses (and ids) for current student (confirmed enrollments only).
  def set_eligible_courses_for_student
    return unless student_user?
    @eligible_course_ids = current_student.enrollments
                                          .where(status: "confirmed")
                                          .pluck(:course_id)
    @eligible_courses    = Course.where(id: @eligible_course_ids).order(:title)
  end

  # True if current user is an admin.
  def admin_user?
    (defined?(current_admin) && current_admin) ||
      (defined?(current_user) && current_user.respond_to?(:admin?) && current_user.admin?)
  end

  # True if current user is a student (not an admin).
  def student_user?
    !admin_user? && (defined?(current_student) && current_student)
  end

  # Must be logged in (student or admin) to write/edit/delete feedback.
  def require_login_for_write
    return if admin_user? || student_user?
    redirect_to login_path, alert: "Please log in.", status: :see_other
  end

  # Students can only modify their own feedback; admins may modify any.
  def require_owner_or_admin
    return if admin_user?
    owner = (@feedback.student_id == current_student&.id)
    redirect_to(feedbacks_path, alert: "Not authorized.", status: :see_other) unless owner
  end


  # Read and normalize filter params once.
  def parse_filter_params
    @course_title     = params[:course_title].to_s.strip if params[:course_title].present?
    @student_username = params[:student_username].to_s.strip if params[:student_username].present?
  end

  # Base scope with eager loading and default ordering.
  def base_feedback_scope
    Feedback.includes(:course, :student).order(created_at: :desc)
  end

  # Apply course title filter (case-insensitive).
  def filter_by_course_title(scope, course_title)
    scope.joins(:course)
         .where("LOWER(courses.title) LIKE ?", "%#{course_title.downcase}%")
  end

  # Apply student username filter (exact match on username).
  def filter_by_student_username(scope, username)
    scope.joins(:student)
         .where(students: { username: username })
  end

  # ---------- Strong Params ----------

  # Admin: full control.
  def admin_feedback_params
    params.require(:feedback).permit(:course_id, :student_id, :rating, :comment)
  end

  # Student create: chooses among own eligible courses; student_id ignored.
  def student_feedback_params
    params.require(:feedback).permit(:course_id, :rating, :comment)
  end

  # Student update: can only change rating/comment.
  def student_update_params
    params.require(:feedback).permit(:rating, :comment)
  end
end
