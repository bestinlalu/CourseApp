class Student < ApplicationRecord
  has_many :enrollments, dependent: :destroy
  has_many :courses, through: :enrollments
  has_many :feedbacks, dependent: :destroy
  attr_accessor :password_confirmation
  before_validation :normalize_phone_number


  validates :username, :password, :name, :email, presence: true # required fields
  validates :email, format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/ } # email format
  validates :username, :email, uniqueness: { case_sensitive: false } # check uniqueness, not case sensitive
  validates :password, confirmation: true, if: -> { password.present? }
  validates :phone_number, allow_blank: true, format: { with: /\A\d{7,15}\z/, message: "must contain only digits(7-15 digits)" }


  def active_courses
    Course.joins(:enrollments)
          .where(enrollments: { student_id: id })
          .where.not(enrollments: { status: "dropped" })
          .distinct
  end

  private

  def normalize_phone_number
    return if phone_number.blank? # phone number is not required, allow blank
    return if phone_number.match?(/[A-Za-z]/) # don't accept letters

    self.phone_number = phone_number.to_s.gsub(/\D/, "") # otherwise, remove possible separators like () or - in phone number
  end
end
