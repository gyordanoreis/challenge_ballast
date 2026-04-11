# frozen_string_literal: true

module Api
  class LibrarianDashboardsController < BaseController
    include Pundit::Authorization

    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

    def pundit_user
      Current.user
    end

    def show
      authorize :dashboard, :librarian?, policy_class: DashboardPolicy

      render json: {
        total_books: Book.count,
        total_borrowed_books: Borrowing.active.count,
        books_due_today: books_due_today_payload,
        members_with_overdue_books: members_with_overdue_payload
      }
    end

    private
      def books_due_today_payload
        Borrowing.active.due_today.includes(:book, member: :user).map do |b|
          {
            borrowing_id: b.id,
            book_id: b.book_id,
            book_title: b.book.title,
            member_id: b.member_id,
            member_email: b.member.user.email,
            due_date: b.due_date
          }
        end
      end

      def members_with_overdue_payload
        Borrowing.overdue.includes(:book, member: :user).order(:member_id, :due_date).group_by(&:member_id).map do |_member_id, rows|
          member = rows.first.member
          {
            member_id: member.id,
            member_email: member.user.email,
            overdue_count: rows.size,
            overdue_borrowings: rows.map do |b|
              {
                borrowing_id: b.id,
                book_id: b.book_id,
                book_title: b.book.title,
                due_date: b.due_date
              }
            end
          }
        end
      end

      def user_not_authorized
        skip_authorization
        render json: { error: "Forbidden" }, status: :forbidden
      end
  end
end
