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
        render json: {
          token: SessionToken.encode(session.id),
          user: user_payload(user)
        }, status: :created
      else
        render json: { error: "Invalid email or password." }, status: :unauthorized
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

      def user_payload(user)
        {
          id: user.id,
          email: user.email,
          profile_type: user.profile_type,
          profile_id: user.profile_id
        }
      end
  end
end
