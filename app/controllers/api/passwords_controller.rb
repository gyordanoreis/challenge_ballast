# frozen_string_literal: true

module Api
  class PasswordsController < BaseController
    allow_unauthenticated_access only: %i[create update]

    rate_limit to: 10, within: 3.minutes, only: :create

    before_action :set_user_by_token, only: :update

    def create
      email = normalize_email(password_request_params[:email])
      user = email.present? && User.find_by(email: email)
      PasswordsMailer.reset(user).deliver_later if user

      head :accepted
    end

    def update
      if @user.update(password_update_params)
        @user.sessions.destroy_all
        head :no_content
      else
        @validation_errors = @user.errors.full_messages
        render partial: "api/shared/validation_errors", formats: :json, status: :unprocessable_entity
      end
    end

    private
      def password_request_params
        params.require(:user).permit(:email)
      end

      def password_update_params
        params.require(:user).permit(:password, :password_confirmation)
      end

      def normalize_email(raw)
        return if raw.blank?

        User.normalize_value_for(:email, raw)
      end

      def set_user_by_token
        @user = User.find_by_password_reset_token!(params[:token])
      rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
        render partial: "api/shared/single_error",
          locals: { message: "Invalid or expired password reset token." },
          formats: :json,
          status: :unprocessable_entity
      end
  end
end
