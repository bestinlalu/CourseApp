# app/models/admin.rb
class Admin < ApplicationRecord
  validates :username, :password, :name, :email, presence: true
  validates :email, format: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/
  validate  :email_no_bad_dots

  before_update :prevent_immutable_changes

  private

  def email_no_bad_dots
    return if email.blank?

    _local, domain = email.split("@", 2)
    return if domain.blank?

    if domain.start_with?(".") || domain.end_with?(".") || domain.include?("..")
      errors.add(:email, "is invalid")
    end
  end

  def prevent_immutable_changes
    if will_save_change_to_username? || will_save_change_to_password?
      errors.add(:base, "Username and password cannot be changed")
      throw :abort
    end
  end
end
