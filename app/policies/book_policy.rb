# frozen_string_literal: true

class BookPolicy < ApplicationPolicy
  def create?
    librarian?
  end

  def edit?
    librarian?
  end

  def update?
    librarian?
  end

  def destroy?
    librarian?
  end

  def index?
    user.present?
  end

  def show?
    user.present?
  end

  def search?
    user.present?
  end

  def borrowings_index?
    user.present?
  end

  private
    def librarian?
      user&.profile_type == "Librarian"
    end
end
