# spec/models/admin_spec.rb
require "rails_helper"

RSpec.describe Admin, type: :model do
  describe "factory" do
    it "is valid with defaults" do
      admin = FactoryBot.build(:admin)
      expect(admin).to be_valid
    end
  end

  describe "validations" do
it "rejects an invalid email" do
  invalids = [
    "bad",                 # no @
    "bad@",                # no domain
    "@bad.com",            # no local
    "bad@@example.com",    # two @
    "bad@example",         # no TLD
    "bad@example..com",    # double dot in domain (blocked by custom check)
    "bad@.example.com",    # leading dot in domain (blocked by custom check)
    "bad@example.com.",    # trailing dot (blocked by custom check)
    "bad example@domain.com" # space in local
  ]

  invalids.each do |bad_email|
    admin = FactoryBot.build(:admin, email: bad_email)
    expect(admin).not_to be_valid, "expected #{bad_email.inspect} to be invalid"
    expect(admin.errors[:email]).to be_present
  end
end

it "accepts a valid email" do
  valids = %w[
    good@example.com
    example@domain.com
    a.b+c-d@sub.example.co
  ]
  valids.each do |ok|
    admin = FactoryBot.build(:admin, email: ok)
    expect(admin).to be_valid, "expected #{ok.inspect} to be valid"
  end
end
end

  describe "immutability on update" do
    let!(:admin) { FactoryBot.create(:admin, username: "original_user", password: "original_pass") }

    it "allows changing name and email" do
      ok = admin.update(name: "New Name", email: "new@example.com")
      expect(ok).to be true
      admin.reload
      expect(admin.name).to eq("New Name")
      expect(admin.email).to eq("new@example.com")
    end

    it "prevents changing username" do
      ok = admin.update(username: "hacker_user")
      expect(ok).to be false
      expect(admin.errors[:base]).to include("Username and password cannot be changed")

      admin.reload
      expect(admin.username).to eq("original_user")
    end

    it "prevents changing password" do
      ok = admin.update(password: "new_secret")
      expect(ok).to be false
      expect(admin.errors[:base]).to include("Username and password cannot be changed")

      admin.reload
      expect(admin.password).to eq("original_pass")
    end

    it "prevents changing both username and password together" do
      ok = admin.update(username: "u2", password: "p2")
      expect(ok).to be false
      expect(admin.errors[:base]).to include("Username and password cannot be changed")

      admin.reload
      expect(admin.username).to eq("original_user")
      expect(admin.password).to eq("original_pass")
    end

    it "raises on update! when blocked by callback" do
      expect {
        admin.update!(username: "boom")
      }.to raise_error(ActiveRecord::RecordNotSaved) # throw :abort causes RecordNotSaved
      admin.reload
      expect(admin.username).to eq("original_user")
    end
  end
end
