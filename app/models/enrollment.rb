class Enrollment < ApplicationRecord
  belongs_to :course
  belongs_to :student

  STATUSES = %w[waitlisted confirmed dropped].freeze

  validates :course, :student, :phone_number, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
end
