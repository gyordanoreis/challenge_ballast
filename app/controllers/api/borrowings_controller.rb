# frozen_string_literal: true

module Api
  class BorrowingsController < BaseController
    include Pundit::Authorization

    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

    def pundit_user
      Current.user
    end

    def create
      member = Current.user.profile
      unless member.is_a?(Member)
        skip_authorization
        return head :forbidden
      end

      book = Book.find_by(id: borrowing_params[:book_id])
      unless book
        skip_authorization
        return head :not_found
      end

      @borrowing = Borrowing.new(member: member, book: book)
      authorize @borrowing, :create?, policy_class: BorrowingPolicy

      if @borrowing.save
        render json: borrowing_json(@borrowing), status: :created
      else
        render json: { errors: @borrowing.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def mark_returned
      @borrowing = Borrowing.active.find_by(id: params[:id])
      unless @borrowing
        skip_authorization
        return head :not_found
      end

      authorize @borrowing, :mark_returned?, policy_class: BorrowingPolicy

      librarian_profile = Current.user.profile
      @borrowing.update!(
        returned_at: Time.current,
        librarian: librarian_profile
      )
      render json: borrowing_json(@borrowing)
    end

    private
      def borrowing_params
        params.require(:borrowing).permit(:book_id)
      end

      def borrowing_json(borrowing)
        {
          id: borrowing.id,
          book_id: borrowing.book_id,
          member_id: borrowing.member_id,
          librarian_id: borrowing.librarian_id,
          borrowed_at: borrowing.borrowed_at,
          due_date: borrowing.due_date,
          returned_at: borrowing.returned_at,
          created_at: borrowing.created_at,
          updated_at: borrowing.updated_at
        }
      end

      def user_not_authorized
        skip_authorization
        render json: { error: "Forbidden" }, status: :forbidden
      end
  end
end
