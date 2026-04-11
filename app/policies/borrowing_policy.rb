# frozen_string_literal: true

class BorrowingPolicy < ApplicationPolicy
  def create?
    user&.profile_type == "Member"
  end

  def mark_returned?
    user&.profile_type == "Librarian"
  end
end
