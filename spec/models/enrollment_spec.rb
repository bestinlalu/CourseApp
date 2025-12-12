# spec/models/enrollment_spec.rb
require "rails_helper"

RSpec.describe Enrollment, type: :model do
  let!(:course)  { FactoryBot.create(:course) }
  let!(:student) { FactoryBot.create(:student) }

  describe "associations" do
    it { is_expected.to belong_to(:course) }
    it { is_expected.to belong_to(:student) }
  end

  describe "validations" do
    it "is valid with required attributes" do
      e = Enrollment.new(course: course, student: student, phone_number: "919-000-0000", status: "confirmed")
      expect(e).to be_valid
    end

    it "requires course" do
      e = Enrollment.new(student: student, phone_number: "919-000-0000", status: "confirmed")
      expect(e).not_to be_valid
      expect(e.errors[:course]).to be_present
    end

    it "requires student" do
      e = Enrollment.new(course: course, phone_number: "919-000-0000", status: "confirmed")
      expect(e).not_to be_valid
      expect(e.errors[:student]).to be_present
    end

    it "requires phone_number" do
      e = Enrollment.new(course: course, student: student, status: "confirmed")
      expect(e).not_to be_valid
      expect(e.errors[:phone_number]).to be_present
    end

    it "requires status" do
      e = Enrollment.new(course: course, student: student, phone_number: "919-000-0000")
      expect(e).not_to be_valid
      expect(e.errors[:status]).to be_present
    end

    it "restricts status to allowed list" do
      allowed = %w[waitlisted confirmed dropped]
      allowed.each do |ok|
        e = Enrollment.new(course: course, student: student, phone_number: "919-000-0000", status: ok)
        expect(e).to be_valid, "expected status #{ok.inspect} to be valid"
      end

      e = Enrollment.new(course: course, student: student, phone_number: "919-000-0000", status: "pending")
      expect(e).not_to be_valid
      expect(e.errors[:status]).to include("is not included in the list")
    end
  end

  describe "constants" do
    it "defines STATUSES as %w[waitlisted confirmed dropped] and is frozen" do
      expect(Enrollment::STATUSES).to eq(%w[waitlisted confirmed dropped])
      expect { Enrollment::STATUSES << "hacked" }.to raise_error(FrozenError)
    end
  end

  describe "persistence sanity" do
    it "persists and reloads correctly" do
      e = Enrollment.create!(course: course, student: student, phone_number: "919-000-0000", status: "waitlisted")
      id = e.id
      e.reload
      expect(e.id).to eq(id)
      expect(e.status).to eq("waitlisted")
      expect(e.course).to eq(course)
      expect(e.student).to eq(student)
    end
  end
end
