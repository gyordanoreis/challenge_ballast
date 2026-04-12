# frozen_string_literal: true

module Api
  class MemberRegistrationsController < BaseController
    allow_unauthenticated_access only: :create

    def create
      email = User.normalize_value_for(:email, registration_params[:email].to_s)
      if email.blank? || User.exists?(email: email)
        return render partial: "api/shared/single_error",
          locals: { message: "An account with this email already exists." },
          formats: :json,
          status: :unprocessable_entity
      end

      user = nil
      ActiveRecord::Base.transaction do
        member = Member.create!
        user = User.create!(
          email: email,
          password: registration_params[:password],
          password_confirmation: registration_params[:password_confirmation],
          profile: member
        )
      end

      session = start_new_session_for(user)
      @session_token = SessionToken.encode(session.id)
      @user = user
      render :create, formats: :json, status: :created
    rescue ActiveRecord::RecordInvalid => e
      @validation_errors = e.record.errors.full_messages
      render partial: "api/shared/validation_errors", formats: :json, status: :unprocessable_entity
    end

    private
      def registration_params
        params.require(:user).permit(:email, :password, :password_confirmation)
      end
  end
end
