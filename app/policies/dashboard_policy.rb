# frozen_string_literal: true

class DashboardPolicy < ApplicationPolicy
  def librarian?
    user&.profile_type == "Librarian"
  end

  def member?
    user&.profile_type == "Member"
  end
end
