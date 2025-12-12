# spec/models/course_spec.rb
require "rails_helper"

RSpec.describe Course, type: :model do
  describe "factory & validations" do
    it "has a valid factory" do
      expect(FactoryBot.build(:course)).to be_valid
    end

    it "requires core attributes" do
      c = Course.new
      expect(c).not_to be_valid
      %i[title instructor_name description schedule capacity waitlist_capacity].each do |attr|
        expect(c.errors[attr]).to be_present
      end
    end

    it "validates nonnegative integer capacity & waitlist_capacity" do
      ok = FactoryBot.build(:course, capacity: 0, waitlist_capacity: 0)
      expect(ok).to be_valid

      neg = FactoryBot.build(:course, capacity: -1)
      expect(neg).not_to be_valid
      expect(neg.errors[:capacity]).to be_present

      nonint = FactoryBot.build(:course, waitlist_capacity: 1.5)
      expect(nonint).not_to be_valid
      expect(nonint.errors[:waitlist_capacity]).to be_present
    end
  end

  describe "scopes" do
    let!(:c1) { FactoryBot.create(:course, title: "Algorithms", description: "Intro to algorithms", instructor_name: "Prof A") }
    let!(:c2) { FactoryBot.create(:course, title: "Databases",  description: "Relational systems",  instructor_name: "Prof B") }
    let!(:c3) { FactoryBot.create(:course, title: "AI Systems", description: "Search & planning",   instructor_name: "Prof A") }

    describe ".search" do
      it "returns all when blank" do
        expect(Course.search(nil).pluck(:id).sort).to eq(Course.all.pluck(:id).sort)
        expect(Course.search("").count).to eq(Course.count)
      end

      it "matches case-insensitively across title/description/instructor" do
        expect(Course.search("algo")).to include(c1)
        expect(Course.search("RELATIONAL")).to include(c2)
        expect(Course.search("prof a")).to match_array([ c1, c3 ])
      end
    end

    describe ".by_instructor" do
      it "returns all when blank" do
        expect(Course.by_instructor(nil).count).to eq(Course.count)
      end

      it "filters by exact instructor name" do
        expect(Course.by_instructor("Prof A")).to match_array([ c1, c3 ])
        expect(Course.by_instructor("Prof B")).to match_array([ c2 ])
      end
    end
  end

  describe "enrollment helpers" do
    let!(:course)  { FactoryBot.create(:course, capacity: 2, waitlist_capacity: 3) }
    let!(:alice)   { FactoryBot.create(:student) }
    let!(:bob)     { FactoryBot.create(:student) }
    let!(:carol)   { FactoryBot.create(:student) }

    def enroll(student:, status:)
      Enrollment.create!(course: course, student: student, phone_number: "919-000-0000", status: status)
    end

    it "counts confirmed and waitlisted correctly" do
      enroll(student: alice, status: "confirmed")
      enroll(student: bob,   status: "waitlisted")
      enroll(student: carol, status: "dropped")

      expect(course.confirmed_count).to eq(1)
      expect(course.waitlisted_count).to eq(1)
    end

    it "computes capacity_left and waitlist_left clamped at 0" do
      # nothing enrolled yet
      expect(course.capacity_left).to eq(2)
      expect(course.waitlist_left).to eq(3)

      enroll(student: alice, status: "confirmed")
      expect(course.capacity_left).to eq(1)

      enroll(student: bob, status: "confirmed")
      expect(course.capacity_left).to eq(0)

      enroll(student: carol, status: "waitlisted")
      expect(course.waitlist_left).to eq(2)
    end

    describe "#status_for and #enrolled?" do
      it "returns nil/false for nil student" do
        expect(course.status_for(nil)).to be_nil
        expect(course.enrolled?(nil)).to be false
      end

      it "returns current non-dropped status and enrolled? truthiness" do
        enroll(student: alice, status: "waitlisted")
        expect(course.status_for(alice)).to eq("waitlisted")
        expect(course.enrolled?(alice)).to be true

        # if the only enrollment is dropped, status_for returns nil & enrolled? false
        Enrollment.where(course: course, student: alice).update_all(status: "dropped")
        expect(course.status_for(alice)).to be_nil
        expect(course.enrolled?(alice)).to be false
      end
    end

    describe "#promote_from_waitlist!" do
      it "does nothing when no capacity left" do
        enroll(student: alice, status: "confirmed")
        enroll(student: bob,   status: "confirmed")
        enroll(student: carol, status: "waitlisted")
        expect(course.capacity_left).to eq(0)

        expect {
          course.promote_from_waitlist!
        }.not_to change { Enrollment.where(course: course, status: "confirmed").count }
      end

      it "promotes the oldest waitlisted when capacity available" do
        # 1 confirmed, capacity 2 -> 1 seat open
        enroll(student: alice, status: "confirmed")

        # two waitlisted in order
        e1 = enroll(student: bob,   status: "waitlisted")
        sleep 0.01 # ensure created_at ordering on fast systems
        e2 = enroll(student: carol, status: "waitlisted")

        expect(course.capacity_left).to eq(1)
        course.promote_from_waitlist!
        e1.reload; e2.reload

        expect(e1.status).to eq("confirmed")
        expect(e2.status).to eq("waitlisted")
      end
    end
  end

  describe "ratings" do
    let!(:course)  { FactoryBot.create(:course) }
    let!(:s1)      { FactoryBot.create(:student) }
    let!(:s2)      { FactoryBot.create(:student) }
    let!(:s3)      { FactoryBot.create(:student) }

    it "returns nil when no feedbacks" do
      expect(course.average_rating).to be_nil
    end

    it "averages ratings to 1 decimal" do
      FactoryBot.create(:feedback, course: course, student: s1, rating: 5, comment: "A")
      FactoryBot.create(:feedback, course: course, student: s2, rating: 4, comment: "B")
      FactoryBot.create(:feedback, course: course, student: s3, rating: 3, comment: "C")
      # (5 + 4 + 3) / 3 = 4.0 -> round(1) => 4.0
      expect(course.average_rating).to eq(4.0)
    end
  end

  describe "dependent destroys" do
    let!(:course)  { FactoryBot.create(:course) }
    let!(:student) { FactoryBot.create(:student) }

    it "destroys enrollments and feedbacks when course is destroyed" do
      e1 = Enrollment.create!(course: course, student: student, phone_number: "919-000-0000", status: "confirmed")
      f1 = FactoryBot.create(:feedback, course: course, student: student, rating: 5, comment: "Great")

      expect { course.destroy! }
        .to change(Enrollment, :count).by(-1)
        .and change(Feedback, :count).by(-1)

      expect { e1.reload }.to raise_error(ActiveRecord::RecordNotFound)
      expect { f1.reload }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
