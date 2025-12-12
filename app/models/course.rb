class Course < ApplicationRecord
  has_many :enrollments, dependent: :destroy
  has_many :students, through: :enrollments
  has_many :feedbacks, dependent: :destroy

  validates :title, :instructor_name, :description, :schedule,
            :capacity, :waitlist_capacity, presence: true

  validates :capacity, :waitlist_capacity,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }


# ----- SEARCH / FILTER -----
# Number of confirmed enrollments for this course.
scope :search, ->(q) {
  return all if q.blank?
  q = "%#{q.downcase}%"
  where("LOWER(title) LIKE :q OR LOWER(description) LIKE :q OR LOWER(instructor_name) LIKE :q", q: q)
}

scope :by_instructor, ->(name) {
  return all if name.blank?
  where(instructor_name: name)
}

# ----- ENROLLMENT COUNTS -----
def confirmed_count
  enrollments.where(status: "confirmed").count
end

# Number of waitlisted enrollments for this course.
def waitlisted_count
  enrollments.where(status: "waitlisted").count
end

# Remaining seats available (never negative).
def capacity_left
  [ capacity - confirmed_count, 0 ].max
end

# Remaining waitlist spots available (never negative).
def waitlist_left
  [ waitlist_capacity - waitlisted_count, 0 ].max
end

# Current status for a given student (nil if none or only dropped)
def status_for(student)
  return nil unless student
  enrollments.where(student_id: student.id).where.not(status: "dropped").pick(:status)
end

# True if the student has a non-dropped enrollment for this course.
def enrolled?(student)
  return false unless student
  enrollments.where(student_id: student.id).where.not(status: "dropped").exists?
end

# Promote the earliest waitlisted enrollment to confirmed if a seat is free.
def promote_from_waitlist!
  return unless capacity_left > 0
  wl = enrollments.where(status: "waitlisted").order(:created_at).first
  wl&.update!(status: "confirmed")
end

# ----- RATINGS -----
# Average rating to one decimal place (or nil if no feedback).
def average_rating
  avg = feedbacks.average(:rating)
  avg&.to_f&.round(1)
end
end
