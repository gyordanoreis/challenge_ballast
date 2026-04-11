# frozen_string_literal: true

require "test_helper"

class ApiBooksTest < ActionDispatch::IntegrationTest
  setup do
    @password = "correct-horse-battery-staple"

    @librarian_profile = Librarian.create!
    @librarian_user = User.create!(
      email: "librarian-books@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @librarian_profile
    )

    @member_profile = Member.create!
    @member_user = User.create!(
      email: "member-books@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member_profile
    )

    @book = Book.create!(
      title: "Structure and Interpretation",
      author: "Abelson et al.",
      genre: "Computer Science",
      isbn: "978-0262010771",
      total_copies: 2
    )

    @book_attrs = {
      title: "The Pragmatic Programmer",
      author: "Hunt and Thomas",
      genre: "Computer Science",
      isbn: "978-0135957059",
      total_copies: 5
    }
  end

  test "member cannot create a book" do
    post api_books_path, params: { book: @book_attrs }, headers: bearer_for(@member_user), as: :json

    assert_response :forbidden
    assert_equal "Forbidden", JSON.parse(response.body)["error"]
  end

  test "librarian can create a book" do
    post api_books_path, params: { book: @book_attrs.merge(isbn: "978-1111111111") }, headers: bearer_for(@librarian_user), as: :json

    assert_response :created
    assert_equal "The Pragmatic Programmer", JSON.parse(response.body)["title"]
  end

  test "member cannot edit a book" do
    get edit_api_book_path(@book), headers: bearer_for(@member_user)

    assert_response :forbidden
    assert_equal "Forbidden", JSON.parse(response.body)["error"]
  end

  test "librarian can edit a book" do
    get edit_api_book_path(@book), headers: bearer_for(@librarian_user)

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal @book.id, body["id"]
    assert_equal "Structure and Interpretation", body["title"]
  end

  test "member cannot update a book" do
    patch api_book_path(@book),
      params: { book: { title: "Renamed" } },
      headers: bearer_for(@member_user),
      as: :json

    assert_response :forbidden
    assert_equal "Forbidden", JSON.parse(response.body)["error"]
  end

  test "librarian can update a book" do
    patch api_book_path(@book),
      params: { book: { title: "SICP", total_copies: 3 } },
      headers: bearer_for(@librarian_user),
      as: :json

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "SICP", body["title"]
    assert_equal 3, body["total_copies"]
    assert_equal "Abelson et al.", body["author"]
  end

  test "unauthenticated request to create book is unauthorized" do
    post api_books_path, params: { book: @book_attrs }, as: :json

    assert_response :unauthorized
    assert_equal "Unauthorized", JSON.parse(response.body)["error"]
  end

  test "member cannot destroy a book" do
    book = Book.create!(
      title: "Disposable",
      author: "Author",
      genre: "Fiction",
      isbn: "978-0000000001",
      total_copies: 1
    )

    delete api_book_path(book), headers: bearer_for(@member_user)

    assert_response :forbidden
    assert_equal "Forbidden", JSON.parse(response.body)["error"]
    assert_predicate book.reload, :persisted?
  end

  test "librarian can destroy a book" do
    book = Book.create!(
      title: "Another Disposable",
      author: "Author",
      genre: "Fiction",
      isbn: "978-0000000002",
      total_copies: 1
    )

    delete api_book_path(book), headers: bearer_for(@librarian_user)

    assert_response :no_content
    assert_not Book.exists?(book.id)
  end

  test "member can search books by title case-insensitively" do
    get search_api_books_path(q: "structure and"), headers: bearer_for(@member_user)

    assert_response :success
    ids = JSON.parse(response.body).map { |row| row["id"] }
    assert_includes ids, @book.id
  end

  test "librarian can search books by author case-insensitively" do
    get search_api_books_path(q: "ABELSON"), headers: bearer_for(@librarian_user)

    assert_response :success
    ids = JSON.parse(response.body).map { |row| row["id"] }
    assert_includes ids, @book.id
  end

  test "authenticated user can search books by genre case-insensitively" do
    get search_api_books_path(q: "computer science"), headers: bearer_for(@member_user)

    assert_response :success
    body = JSON.parse(response.body)
    assert_operator body.size, :>=, 1
    assert(body.any? { |row| row["genre"] == "Computer Science" })
  end

  test "unauthenticated search is unauthorized" do
    get search_api_books_path(q: "anything")

    assert_response :unauthorized
  end

  private
    def bearer_for(user)
      post api_session_path, params: { user: { email: user.email, password: @password } }, as: :json
      token = JSON.parse(response.body)["token"]
      { "Authorization" => "Bearer #{token}" }
    end
end
