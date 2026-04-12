# frozen_string_literal: true

module Api
  class SessionsController < BaseController
    allow_unauthenticated_access only: :create

    rate_limit to: 10, within: 3.minutes, only: :create
    rate_limit to: 10, within: 3.minutes, only: :destroy

    def create
      attrs = session_create_params
      outcome = SessionCreateService.call(raw_email: attrs[:email], password: attrs[:password])

      if outcome.success?
        session = start_new_session_for(outcome.user)
        @session_token = SessionToken.encode(session.id)
        @user = outcome.user
        render :create, formats: :json, status: :created
      else
        render partial: "api/shared/single_error",
          locals: { message: outcome.single_error_message },
          formats: :json,
          status: :unauthorized
      end
    end

    def destroy
      terminate_session
      head :no_content
    end

    private
      def session_create_params
        params.require(:user).permit(:email, :password)
      end
  end
end
