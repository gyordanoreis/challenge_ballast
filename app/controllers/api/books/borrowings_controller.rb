# frozen_string_literal: true

module Api
  module Books
    class BorrowingsController < BaseController
      include Api::Pagination
      include Pundit::Authorization

      after_action :verify_authorized
      rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

      def pundit_user
        Current.user
      end

      def index
        @book = Book.find_by(id: params[:book_id])
        unless @book
          skip_authorization
          return head :not_found
        end

        authorize @book, :borrowings_index?

        outcome = BookBorrowingsIndexService.call(
          book: @book,
          user: Current.user,
          scope: params[:scope]
        )

        unless outcome.success?
          return render partial: "api/shared/single_error",
            locals: { message: "Invalid scope." },
            formats: :json,
            status: :bad_request
        end

        @borrowings, @pagination = paginate(outcome.borrowings)
        render :index, formats: :json
      end

      private
        def user_not_authorized
          skip_authorization
          render_json_forbidden
        end
    end
  end
end
