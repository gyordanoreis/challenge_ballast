# frozen_string_literal: true

module Api
  class LibrarianInvitesController < BaseController
    include Pundit::Authorization

    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

    def pundit_user
      Current.user
    end

    def create
      inviter = Current.user.profile
      authorize(inviter, :create?, policy_class: LibrarianInvitePolicy)
      outcome = LibrarianInviteService.call(inviter: inviter, raw_email: invite_params[:email])

      unless outcome.success?
        return render_invite_failure(outcome)
      end

      @librarian = outcome.librarian
      @user = outcome.user
      render :create, formats: :json, status: :created
    end

    private
      def invite_params
        params.require(:librarian_invite).permit(:email)
      end

      def render_invite_failure(outcome)
        if outcome.single_error_message.present?
          render partial: "api/shared/single_error",
            locals: { message: outcome.single_error_message },
            formats: :json,
            status: :unprocessable_entity
        else
          @validation_errors = outcome.validation_errors
          render partial: "api/shared/validation_errors", formats: :json, status: :unprocessable_entity
        end
      end

      def user_not_authorized
        skip_authorization
        render_json_forbidden
      end
  end
end
