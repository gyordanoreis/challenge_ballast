# frozen_string_literal: true

module Api
  class MemberRegistrationsController < BaseController
    allow_unauthenticated_access only: :create

    def create
      outcome = MemberRegistrationService.call(
        raw_email: registration_params[:email],
        password: registration_params[:password],
        password_confirmation: registration_params[:password_confirmation]
      )

      unless outcome.success?
        return render_registration_failure(outcome)
      end

      session = start_new_session_for(outcome.user)
      @session_token = SessionToken.encode(session.id)
      @user = outcome.user
      render :create, formats: :json, status: :created
    end

    private
      def registration_params
        params.require(:user).permit(:email, :password, :password_confirmation)
      end

      def render_registration_failure(outcome)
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
  end
end
