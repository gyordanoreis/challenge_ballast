# frozen_string_literal: true

module Api
  class MemberDashboardsController < BaseController
    include Pundit::Authorization

    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

    def pundit_user
      Current.user
    end

    def show
      authorize :dashboard, :member?, policy_class: DashboardPolicy

      member = Current.user.profile
      active = member.borrowings.active.includes(:book).order(:due_date)
      rows = active.map { |b| borrowing_row(b) }
      overdue_rows = active.select { |b| b.due_date < Time.current }.map { |b| borrowing_row(b) }

      render json: {
        borrowings: rows,
        overdue_borrowings: overdue_rows
      }
    end

    private
      def borrowing_row(borrowing)
        {
          borrowing_id: borrowing.id,
          book_id: borrowing.book_id,
          book_title: borrowing.book.title,
          borrowed_at: borrowing.borrowed_at,
          due_date: borrowing.due_date,
          is_overdue: borrowing.due_date < Time.current
        }
      end

      def user_not_authorized
        skip_authorization
        render json: { error: "Forbidden" }, status: :forbidden
      end
  end
end
