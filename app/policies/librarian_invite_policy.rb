# frozen_string_literal: true

class LibrarianInvitePolicy < ApplicationPolicy
  def create?
    user&.profile_type == "Librarian"
  end
end
