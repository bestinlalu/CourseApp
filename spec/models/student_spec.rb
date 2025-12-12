require "rails_helper"

RSpec.describe Student, type: :model do
  subject(:student) { build(:student) }

  describe "validations" do
    it { is_expected.to validate_presence_of(:username) }
    it { is_expected.to validate_presence_of(:password) }
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:email) }

    it "enforces case-insensitive uniqueness of username and email" do
      create(:student, username: "Alice", email: "ALICE@EXAMPLE.com")
      dup_user = build(:student, username: "alice")
      dup_mail = build(:student, email: "alice@example.COM")
      expect(dup_user).not_to be_valid
      expect(dup_user.errors[:username]).to be_present
      expect(dup_mail).not_to be_valid
      expect(dup_mail.errors[:email]).to be_present
    end

    it "rejects invalid email format" do
      student.email = "bad@@"
      expect(student).not_to be_valid
      expect(student.errors[:email]).to be_present
    end

    it "accepts digits only for phone numbers" do
      s = Student.new(username: "u2", password: "p", name: "N", email: "u2@example.com", phone_number: "9195551234")
      expect(s).to be_valid
      s = Student.new(username: "u4", password: "p", name: "N", email: "u4@example.com", phone_number: "919-ABC-1234")
      expect(s).not_to be_valid
      expect(s.errors[:phone_number].join).to match(/digits/i)
    end
  end

  describe "associations" do
    it { is_expected.to have_many(:enrollments).dependent(:destroy) }
    it { is_expected.to have_many(:courses).through(:enrollments) }
    it { is_expected.to have_many(:feedbacks).dependent(:destroy) }
  end

  describe "dependent destroy of enrollments" do
    let!(:student) { create(:student) }
    let!(:course1) { Course.create!(title: "C1", instructor_name: "Prof A", description: "d", schedule: "Mon", capacity: 10, waitlist_capacity: 0) }
    let!(:course2) { Course.create!(title: "C2", instructor_name: "Prof B", description: "d", schedule: "Tue", capacity: 10, waitlist_capacity: 0) }

    let!(:enr1) { Enrollment.create!(student: student, course: course1, status: "confirmed", phone_number: student.phone_number) }
    let!(:enr2) { Enrollment.create!(student: student, course: course2, status: "waitlisted", phone_number: student.phone_number) }

    it "destroys the student's enrollments when the student is destroyed" do
      expect {
        student.destroy
      }.to change { Enrollment.where(student_id: student.id).count }.from(2).to(0)
    end
  end

  describe "dependent destroy of feedbacks" do
    let!(:course)  { Course.create!(title: "Algo", instructor_name: "Prof X", description: "d", schedule: "Mon", capacity: 1, waitlist_capacity: 1) }
    let!(:student) { create(:student) }
  
    it "destroys the student's feedback when the student is destroyed" do
      fb = Feedback.create!(course: course, student: student, rating: 5, comment: "Great!")
      expect {
        student.destroy!
      }.to change { Feedback.where(id: fb.id).count }.from(1).to(0)
    end
  end
  

end
