# frozen_string_literal: true

module Api
  class SessionsController < BaseController
    allow_unauthenticated_access only: :create

    rate_limit to: 10, within: 3.minutes, only: :create
    rate_limit to: 10, within: 3.minutes, only: :destroy

    def create
      attrs = session_create_params
      email = normalize_email(attrs[:email])
      user = email.present? && User.authenticate_by(email: email, password: attrs[:password])

      if user
        session = start_new_session_for(user)
        @session_token = SessionToken.encode(session.id)
        @user = user
        render :create, formats: :json, status: :created
      else
        render partial: "api/shared/single_error",
          locals: { message: "Invalid email or password." },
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

      def normalize_email(raw)
        return if raw.blank?

        User.normalize_value_for(:email, raw)
      end
  end
end
