# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API books (index, librarian CRUD, authenticated search)", type: :request do
  before do
    @password = RequestSpecHelpers::DEFAULT_PASSWORD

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

  it "allows member to list all books" do
    get api_books_path, headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    books = body["books"]
    meta = body["meta"]
    ids = books.map { |row| row["id"] }
    expect(ids).to include(@book.id)
    expect(books.first).to include("id", "title", "author", "genre", "isbn", "total_copies")
    expect(meta["page"]).to eq(1)
    expect(meta["per_page"]).to eq(25)
    expect(meta["total_count"]).to eq(1)
    expect(meta["total_pages"]).to eq(1)
  end

  it "allows librarian to list all books" do
    get api_books_path, headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    books = JSON.parse(response.body)["books"]
    expect(books.map { |row| row["id"] }).to include(@book.id)
  end

  it "paginates book index with page and per_page" do
    2.times do |i|
      Book.create!(
        title: "Page Book #{i}",
        author: "A",
        genre: "G",
        isbn: "978-page-#{i}",
        total_copies: 1
      )
    end

    get api_books_path(page: 1, per_page: 2), headers: bearer_headers_for(@member_user)

    body = JSON.parse(response.body)
    expect(body["books"].size).to eq(2)
    expect(body["meta"]["total_count"]).to eq(3)
    expect(body["meta"]["total_pages"]).to eq(2)

    get api_books_path(page: 2, per_page: 2), headers: bearer_headers_for(@member_user)

    body = JSON.parse(response.body)
    expect(body["books"].size).to eq(1)
    expect(body["meta"]["page"]).to eq(2)
  end

  it "returns unauthorized for unauthenticated index" do
    get api_books_path

    expect(response).to have_http_status(:unauthorized)
  end

  it "allows member to show a book" do
    get api_book_path(@book), headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["id"]).to eq(@book.id)
    expect(body["title"]).to eq("Structure and Interpretation")
    expect(body["available_copies"]).to eq(2)
  end

  it "allows librarian to show a book" do
    get api_book_path(@book), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["isbn"]).to eq("978-0262010771")
    expect(body["available_copies"]).to eq(2)
  end

  it "includes available_copies net of active borrowings on show" do
    Borrowing.create!(
      member: @member_profile,
      book: @book,
      borrowed_at: Time.current,
      due_date: Borrowing.loan_period_days.days.from_now,
      returned_at: nil
    )

    get api_book_path(@book), headers: bearer_headers_for(@librarian_user)

    expect(JSON.parse(response.body)["available_copies"]).to eq(1)
  end

  it "returns unauthorized for unauthenticated show" do
    get api_book_path(@book)

    expect(response).to have_http_status(:unauthorized)
  end

  it "forbids member from creating a book" do
    post api_books_path, params: { book: @book_attrs }, headers: bearer_headers_for(@member_user), as: :json

    expect(response).to have_http_status(:forbidden)
    expect(JSON.parse(response.body)["error"]).to eq("Forbidden")
  end

  it "allows librarian to create a book" do
    post api_books_path, params: { book: @book_attrs.merge(isbn: "978-1111111111") }, headers: bearer_headers_for(@librarian_user), as: :json

    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body)["title"]).to eq("The Pragmatic Programmer")
  end

  it "forbids member from editing a book" do
    get edit_api_book_path(@book), headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:forbidden)
    expect(JSON.parse(response.body)["error"]).to eq("Forbidden")
  end

  it "allows librarian to edit a book" do
    get edit_api_book_path(@book), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["id"]).to eq(@book.id)
    expect(body["title"]).to eq("Structure and Interpretation")
    expect(body).not_to have_key("available_copies")
  end

  it "forbids member from updating a book" do
    patch api_book_path(@book),
      params: { book: { title: "Renamed" } },
      headers: bearer_headers_for(@member_user),
      as: :json

    expect(response).to have_http_status(:forbidden)
    expect(JSON.parse(response.body)["error"]).to eq("Forbidden")
  end

  it "allows librarian to update a book" do
    patch api_book_path(@book),
      params: { book: { title: "SICP", total_copies: 3 } },
      headers: bearer_headers_for(@librarian_user),
      as: :json

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["title"]).to eq("SICP")
    expect(body["total_copies"]).to eq(3)
    expect(body["author"]).to eq("Abelson et al.")
  end

  it "returns unauthorized for unauthenticated create" do
    post api_books_path, params: { book: @book_attrs }, as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body)["error"]).to eq("Unauthorized")
  end

  it "forbids member from destroying a book" do
    book = Book.create!(
      title: "Disposable",
      author: "Author",
      genre: "Fiction",
      isbn: "978-0000000001",
      total_copies: 1
    )

    delete api_book_path(book), headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:forbidden)
    expect(JSON.parse(response.body)["error"]).to eq("Forbidden")
    expect(book.reload).to be_persisted
  end

  it "allows librarian to destroy a book" do
    book = Book.create!(
      title: "Another Disposable",
      author: "Author",
      genre: "Fiction",
      isbn: "978-0000000002",
      total_copies: 1
    )

    delete api_book_path(book), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:no_content)
    expect(Book.exists?(book.id)).to be false
  end

  it "allows member to search books by title case-insensitively" do
    get search_api_books_path(q: "structure and"), headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:ok)
    books = JSON.parse(response.body)["books"]
    ids = books.map { |row| row["id"] }
    expect(ids).to include(@book.id)
  end

  it "allows librarian to search books by author case-insensitively" do
    get search_api_books_path(q: "ABELSON"), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    books = JSON.parse(response.body)["books"]
    ids = books.map { |row| row["id"] }
    expect(ids).to include(@book.id)
  end

  it "allows authenticated user to search books by genre case-insensitively" do
    get search_api_books_path(q: "computer science"), headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    books = body["books"]
    expect(books.size).to be >= 1
    expect(books.any? { |row| row["genre"] == "Computer Science" }).to be true
  end

  it "returns unauthorized for unauthenticated search" do
    get search_api_books_path(q: "anything")

    expect(response).to have_http_status(:unauthorized)
  end
end
