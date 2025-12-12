# app/controllers/carts_controller.rb
class CartsController < ApplicationController
  # Ensure only logged-in students can access cart actions
  before_action :require_student

  # POST /cart/add
  # Adds a course to the session-backed cart, then returns to courses list.
  def add
    add_to_cart(params[:course_id].to_i)
    redirect_to courses_path, notice: "Course added to carts."
  end

  # DELETE /cart/remove
  # Removes a course from the session-backed cart, then returns to checkout page.
  def remove
    remove_from_cart(params[:course_id].to_i)
    redirect_to checkout_cart_path, notice: "Course removed from carts."
  end

  # GET /cart/checkout
  # Loads the selected Course records for display on the checkout page.
  def checkout
    @courses = Course.find(session[:cart] || [])
  end

  # POST /cart/save
  # Attempts to enroll the current student in all courses currently in the cart.
  # - Creates confirmed or waitlisted Enrollment depending on availability.
  # - Skips if already enrolled (confirmed/waitlisted) or course has no space/waitlist.
  # - Clears the cart on success, redirects to enrollments.
  # - On failure, logs and redirects to dashboard with error message.
  def save
    enroll_selected_courses
    clear_cart
    redirect_to enrollments_path, notice: "Enrolled in selected courses."
  rescue StandardError => e
    log_enrollment_failure(e)
    redirect_to dashboard_path, alert: "Error during enrollment: #{e.message}"
  end

  private

  # Guard: requires a logged-in student (no admin access here).
  def require_student
    unless current_student.present?
      redirect_to login_path, alert: "Please log in as a student." and return
    end
  end

  # Core enrollment loop:
  # Iterates through course_ids in the cart and creates an Enrollment when appropriate.
  def enroll_selected_courses
    cart.each do |course_id|
      course = Course.find(course_id)

      # Skip if this student already has a confirmed or waitlisted spot for this course.
      next if already_enrolled?(course)

      # Decide between "confirmed" (seats available) or "waitlisted" (waitlist available).
      status = determine_enrollment_status(course)

      # If neither seats nor waitlist are available, skip silently.
      next if status.nil?

      log_enrollment_attempt(course)

      # Note: create! to surface/propagate validation errors up to rescue.
      Enrollment.create!(
        student: current_student,
        course: course,
        status: status,
        phone_number: current_student.try(:phone_number)
      )
    end
  end

  # Predicate: has this student already enrolled or been waitlisted for the course?
  def already_enrolled?(course)
    course.enrollments.exists?(
      student_id: current_student.id,
      status: %w[confirmed waitlisted]
    )
  end

  # Returns "confirmed" if seats remain, "waitlisted" if waitlist remains, or nil otherwise.
  def determine_enrollment_status(course)
    if course.capacity_left > 0
      "confirmed"
    elsif course.waitlist_left > 0
      "waitlisted"
    else
      nil
    end
  end

  # Resets the cart after enrollment attempt completes.
  def clear_cart
    session[:cart] = []
  end

  # Log helpers keep the main flow clean and testable.
  def log_enrollment_attempt(course)
    Rails.logger.info "Trying to create enrollment for course #{course.id} and student #{current_student.id}"
  end

  def log_enrollment_failure(error)
    Rails.logger.info "Enrollment failed: #{error.message}"
  end
end
