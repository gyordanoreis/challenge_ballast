# frozen_string_literal: true

module Api
  class BooksController < BaseController
    include Api::Pagination
    include Pundit::Authorization

    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

    def pundit_user
      Current.user
    end

    def index
      authorize Book, :index?
      @books, @pagination = paginate(Book.order(:id))
      render :index, formats: :json
    end

    def show
      @book = Book.find(params[:id])
      authorize @book
      render partial: "api/books/book",
        locals: { book: @book, include_available_copies: true },
        formats: :json
    end

    def create
      @book = Book.new(book_params)
      authorize @book
      if @book.save
        render partial: "api/books/book", locals: { book: @book }, formats: :json, status: :created
      else
        @validation_errors = @book.errors.full_messages
        render partial: "api/shared/validation_errors", formats: :json, status: :unprocessable_entity
      end
    end

    def edit
      @book = Book.find(params[:id])
      authorize @book, :edit?
      render partial: "api/books/book", locals: { book: @book }, formats: :json
    end

    def update
      @book = Book.find(params[:id])
      authorize @book, :update?
      if @book.update(book_params)
        render partial: "api/books/book", locals: { book: @book }, formats: :json
      else
        @validation_errors = @book.errors.full_messages
        render partial: "api/shared/validation_errors", formats: :json, status: :unprocessable_entity
      end
    end

    def destroy
      @book = Book.find(params[:id])
      authorize @book, :destroy?
      @book.destroy!
      head :no_content
    end

    def search
      authorize Book, :search?
      @books, @pagination = paginate(Book.search(search_query_param).order(:id))
      render :index, formats: :json
    end

    private
      def search_query_param
        params.fetch(:q, "")
      end

      def book_params
        params.require(:book).permit(:title, :author, :genre, :isbn, :total_copies)
      end

      def user_not_authorized
        skip_authorization
        render_json_forbidden
      end
  end
end
