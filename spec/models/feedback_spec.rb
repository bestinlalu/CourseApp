# spec/models/feedback_spec.rb
require 'rails_helper'

RSpec.describe Feedback, type: :model do
  let!(:course)  { FactoryBot.create(:course) }
  let!(:student) { FactoryBot.create(:student) }

  describe "valid factory" do
    it "is valid with defaults" do
      fb = FactoryBot.build(:feedback, course: course, student: student)
      expect(fb).to be_valid
    end
  end

  describe "associations presence" do
    it "requires a course" do
      fb = FactoryBot.build(:feedback, course: nil, student: student)
      expect(fb).not_to be_valid
      expect(fb.errors[:course]).to be_present
    end

    it "requires a student" do
      fb = FactoryBot.build(:feedback, course: course, student: nil)
      expect(fb).not_to be_valid
      expect(fb.errors[:student]).to be_present
    end
  end

  describe "comment presence" do
    it "requires comment" do
      fb = FactoryBot.build(:feedback, course: course, student: student, comment: nil)
      expect(fb).not_to be_valid
      expect(fb.errors[:comment]).to be_present
    end
  end

  describe "rating validation (integer 1..5)" do
    it "accepts 1 and 5 (bounds)" do
      fb1 = FactoryBot.build(:feedback, course: course, student: student, rating: 1, comment: "ok")
      fb5 = FactoryBot.build(:feedback, course: course, student: student, rating: 5, comment: "ok")
      expect(fb1).to be_valid
      expect(fb5).to be_valid
    end

    it "rejects 0 and 6 (out of range)" do
      fb0 = FactoryBot.build(:feedback, course: course, student: student, rating: 0, comment: "bad")
      fb6 = FactoryBot.build(:feedback, course: course, student: student, rating: 6, comment: "bad")
      expect(fb0).not_to be_valid
      expect(fb6).not_to be_valid
      expect(fb0.errors[:rating]).to be_present
      expect(fb6.errors[:rating]).to be_present
    end

    it "rejects non-integer (e.g., 3.5)" do
      fb = FactoryBot.build(:feedback, course: course, student: student, rating: 3.5, comment: "bad")
      expect(fb).not_to be_valid
      expect(fb.errors[:rating]).to be_present
    end

    it "rejects nil rating" do
      fb = FactoryBot.build(:feedback, course: course, student: student, rating: nil, comment: "bad")
      expect(fb).not_to be_valid
      expect(fb.errors[:rating]).to be_present
    end
  end

  describe "uniqueness per student+course" do
    it "disallows duplicate feedback by the same student for the same course" do
      FactoryBot.create(:feedback, course: course, student: student, rating: 4, comment: "first")

      dup = FactoryBot.build(:feedback, course: course, student: student, rating: 5, comment: "dup")
      expect(dup).not_to be_valid
      expect(dup.errors[:student_id]).to include(
        "You already submitted feedback for this course. You can edit your existing feedback."
      )
    end

    it "allows same student to review a different course" do
      other_course = FactoryBot.create(:course, title: "Different Course")
      FactoryBot.create(:feedback, course: course, student: student, rating: 4, comment: "ok")
      fb = FactoryBot.build(:feedback, course: other_course, student: student, rating: 5, comment: "ok2")
      expect(fb).to be_valid
    end

    it "allows different students to review the same course" do
      other_student = FactoryBot.create(:student)
      FactoryBot.create(:feedback, course: course, student: student, rating: 4, comment: "ok")
      fb = FactoryBot.build(:feedback, course: course, student: other_student, rating: 5, comment: "ok2")
      expect(fb).to be_valid
    end
  end
end
