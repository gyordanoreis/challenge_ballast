# frozen_string_literal: true

module Api
  class BooksController < BaseController
    BOOK_JSON_COLUMNS = %i[id title author genre isbn total_copies created_at updated_at].freeze

    include Pundit::Authorization

    after_action :verify_authorized
    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

    def pundit_user
      Current.user
    end

    def index
      authorize Book, :index?
      render_book_rows(Book.order(:id))
    end

    def create
      @book = Book.new(book_params)
      authorize @book
      if @book.save
        render json: book_json(@book), status: :created
      else
        render json: { errors: @book.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def edit
      @book = Book.find(params[:id])
      authorize @book, :edit?
      render json: book_json(@book)
    end

    def update
      @book = Book.find(params[:id])
      authorize @book, :update?
      if @book.update(book_params)
        render json: book_json(@book)
      else
        render json: { errors: @book.errors.full_messages }, status: :unprocessable_entity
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
      render_book_rows(Book.search(search_query_param))
    end

    private
      def render_book_rows(relation)
        rows = relation.pluck(*BOOK_JSON_COLUMNS)
        render json: rows.map { |values| BOOK_JSON_COLUMNS.zip(values).to_h }
      end

      def search_query_param
        params.fetch(:q, "")
      end

      def book_params
        params.require(:book).permit(:title, :author, :genre, :isbn, :total_copies)
      end

      def book_json(book)
        BOOK_JSON_COLUMNS.index_with { |column| book.public_send(column) }
      end

      def user_not_authorized
        skip_authorization
        render json: { error: "Forbidden" }, status: :forbidden
      end
  end
end
