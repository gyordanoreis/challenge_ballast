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
      @active_borrowings = member.borrowings.active.includes(:book).order(:due_date)
      @returned_borrowings = member.borrowings.returned.includes(:book).order(returned_at: :desc)

      render :show, formats: :json
    end

    private
      def user_not_authorized
        skip_authorization
        render_json_forbidden
      end
  end
end
