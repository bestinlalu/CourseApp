class Cart < ApplicationRecord
  has_many :enrollments
  has_many :courses, through: :enrollments

end
