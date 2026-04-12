# frozen_string_literal: true

# Builds the borrowings relation for a book, filtered by viewer role and optional scope.
class BookBorrowingsIndexService
  ALLOWED_SCOPES = %w[active overdue due_today returned].freeze

  Outcome = Struct.new(:borrowings, :error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  class << self
    def call(book:, user:, scope: nil)
      new(book: book, user: user, scope: scope).call
    end
  end

  def initialize(book:, user:, scope: nil)
    @book = book
    @user = user
    @scope = scope
  end

  def call
    rel = @book.borrowings.includes(member: :user).order(:id)
    rel = rel.where(member: @user.profile) if @user.profile_type == "Member"

    normalized = @scope.to_s.strip.presence
    if normalized.present?
      unless ALLOWED_SCOPES.include?(normalized)
        return Outcome.new(borrowings: nil, error: :invalid_scope)
      end

      rel = apply_scope(rel, normalized)
    end

    Outcome.new(borrowings: rel, error: nil)
  end

  private
    def apply_scope(rel, name)
      case name
      when "active" then rel.active
      when "overdue" then rel.overdue
      when "due_today" then rel.due_today
      when "returned" then rel.returned
      end
    end
end
