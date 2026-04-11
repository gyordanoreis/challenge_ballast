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
        return render json: { error: "Invalid or email already taken." }, status: :unprocessable_entity
      end

      random_password = SecureRandom.hex(24)
      librarian = nil
      user = nil
      ActiveRecord::Base.transaction do
        librarian = Librarian.create!(invited_by: inviter)
        user = User.create!(
          email: email,
          password: random_password,
          password_confirmation: random_password,
          profile: librarian
        )
      end

      PasswordsMailer.reset(user).deliver_now

      render json: {
        librarian_id: librarian.id,
        user_id: user.id,
        email: user.email,
        invited_by_id: librarian.invited_by_id,
        message: "Password reset email sent."
      }, status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
    end

    private
      def invite_params
        params.require(:librarian_invite).permit(:email)
      end

      def user_not_authorized
        skip_authorization
        render json: { error: "Forbidden" }, status: :forbidden
      end
  end
end
