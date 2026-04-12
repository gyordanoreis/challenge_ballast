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

      @books_due_today = Borrowing.active.due_today.includes(:book, member: :user)
      @overdue_by_member = Borrowing.overdue.includes(:book, member: :user).order(:member_id, :due_date).group_by(&:member_id)

      render :show, formats: :json
    end

    private
      def user_not_authorized
        skip_authorization
        render_json_forbidden
      end
  end
end
