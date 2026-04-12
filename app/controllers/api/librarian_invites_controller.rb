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
      unless inviter.is_a?(Librarian)
        skip_authorization
        return head :forbidden
      end

      authorize(Librarian.new(invited_by: inviter), :create?, policy_class: LibrarianInvitePolicy)

      email = User.normalize_value_for(:email, invite_params[:email].to_s)
      if email.blank? || User.exists?(email: email)
        return render partial: "api/shared/single_error",
          locals: { message: "Invalid or email already taken." },
          formats: :json,
          status: :unprocessable_entity
      end

      random_password = SecureRandom.hex(24)
      ActiveRecord::Base.transaction do
        @librarian = Librarian.create!(invited_by: inviter)
        @user = User.create!(
          email: email,
          password: random_password,
          password_confirmation: random_password,
          profile: @librarian
        )
      end

      PasswordsMailer.reset(@user).deliver_now

      render :create, formats: :json, status: :created
    rescue ActiveRecord::RecordInvalid => e
      @validation_errors = e.record.errors.full_messages
      render partial: "api/shared/validation_errors", formats: :json, status: :unprocessable_entity
    end

    private
      def invite_params
        params.require(:librarian_invite).permit(:email)
      end

      def user_not_authorized
        skip_authorization
        render_json_forbidden
      end
  end
end
