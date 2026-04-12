# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API book borrowings index (librarian vs member, scoped)", type: :request do
  before do
    @password = RequestSpecHelpers::DEFAULT_PASSWORD

    @librarian = Librarian.create!
    @librarian_user = User.create!(
      email: "lib-book-bor@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @librarian
    )

    @member_one = Member.create!
    @member_one_user = User.create!(
      email: "mem1-book-bor@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member_one
    )

    @member_two = Member.create!
    @member_two_user = User.create!(
      email: "mem2-book-bor@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member_two
    )

    @book = Book.create!(
      title: "Index Book",
      author: "Author",
      genre: "Fiction",
      isbn: "978-book-bor-idx-1",
      total_copies: 5
    )

    @borrowing_one = Borrowing.create!(
      member: @member_one,
      book: @book,
      borrowed_at: Time.zone.parse("2026-05-01 10:00"),
      due_date: Time.zone.parse("2026-05-15 10:00"),
      returned_at: nil
    )

    @borrowing_two = Borrowing.create!(
      member: @member_two,
      book: @book,
      borrowed_at: Time.zone.parse("2026-05-02 10:00"),
      due_date: Time.zone.parse("2026-05-16 10:00"),
      returned_at: nil
    )
  end

  it "returns unauthorized without a token" do
    get api_book_borrowings_path(@book)

    expect(response).to have_http_status(:unauthorized)
  end

  it "returns not found for an unknown book" do
    get api_book_borrowings_path(999_999_999), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:not_found)
  end

  it "returns bad request for an invalid scope" do
    get api_book_borrowings_path(@book, scope: "nope"), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:bad_request)
    expect(JSON.parse(response.body)["error"]).to eq("Invalid scope.")
  end

  it "returns all borrowings for a librarian with member_email and dates" do
    get api_book_borrowings_path(@book), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    rows = body["borrowings"]
    meta = body["meta"]
    expect(rows.size).to eq(2)
    expect(meta["total_count"]).to eq(2)
    expect(meta["total_pages"]).to eq(1)
    emails = rows.map { |r| r["member_email"] }.sort
    expect(emails).to eq([ "mem1-book-bor@example.com", "mem2-book-bor@example.com" ].sort)
    rows.each do |row|
      expect(row).to include("id", "book_id", "member_email", "borrowed_at", "due_date")
      expect(row["book_id"]).to eq(@book.id)
      expect(row["borrowed_at"]).to be_present
      expect(row["due_date"]).to be_present
    end
  end

  it "returns only the member's borrowings for a member" do
    get api_book_borrowings_path(@book), headers: bearer_headers_for(@member_one_user)

    expect(response).to have_http_status(:ok)
    rows = JSON.parse(response.body)["borrowings"]
    expect(rows.size).to eq(1)
    expect(rows.first["id"]).to eq(@borrowing_one.id)
    expect(rows.first["member_email"]).to eq("mem1-book-bor@example.com")
  end

  it "filters to overdue when scope=overdue" do
    travel_to Time.zone.parse("2026-06-10 12:00:00") do
      od_book = Book.create!(
        title: "Overdue API Book",
        author: "A",
        genre: "G",
        isbn: "978-od-api-1",
        total_copies: 2
      )
      overdue = Borrowing.create!(
        member: @member_one,
        book: od_book,
        borrowed_at: Time.zone.parse("2026-05-01 10:00"),
        due_date: Time.zone.parse("2026-06-01 10:00"),
        returned_at: nil
      )
      Borrowing.create!(
        member: @member_two,
        book: od_book,
        borrowed_at: Time.zone.parse("2026-05-01 10:00"),
        due_date: Time.zone.parse("2026-06-20 10:00"),
        returned_at: nil
      )

      get api_book_borrowings_path(od_book, scope: "overdue"), headers: bearer_headers_for(@librarian_user)

      expect(response).to have_http_status(:ok)
      ids = JSON.parse(response.body)["borrowings"].map { |r| r["id"] }
      expect(ids).to eq([ overdue.id ])
    end
  end

  it "filters to active when scope=active" do
    other = Member.create!
    Borrowing.create!(
      member: other,
      book: @book,
      borrowed_at: 3.months.ago,
      due_date: 2.months.ago,
      returned_at: 1.month.ago
    )

    get api_book_borrowings_path(@book, scope: "active"), headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    ids = JSON.parse(response.body)["borrowings"].map { |r| r["id"] }.sort
    expect(ids).to eq([ @borrowing_one.id, @borrowing_two.id ].sort)
  end

  it "filters to due_today when scope=due_today" do
    travel_to Time.zone.parse("2026-07-20 14:00:00") do
      dt_book = Book.create!(
        title: "Due Today API",
        author: "A",
        genre: "G",
        isbn: "978-dt-api-1",
        total_copies: 2
      )
      due_row = Borrowing.create!(
        member: @member_one,
        book: dt_book,
        borrowed_at: Time.zone.parse("2026-07-19 10:00"),
        due_date: Time.zone.parse("2026-07-20 18:00"),
        returned_at: nil
      )

      get api_book_borrowings_path(dt_book, scope: "due_today"), headers: bearer_headers_for(@librarian_user)

      expect(response).to have_http_status(:ok)
      rows = JSON.parse(response.body)["borrowings"]
      expect(rows.map { |r| r["id"] }).to eq([ due_row.id ])
    end
  end

  it "paginates borrowings index" do
    m3 = Member.create!
    User.create!(
      email: "mem3-book-bor@example.com",
      password: @password,
      password_confirmation: @password,
      profile: m3
    )
    Borrowing.create!(
      member: m3,
      book: @book,
      borrowed_at: Time.zone.parse("2026-05-03 10:00"),
      due_date: Time.zone.parse("2026-05-17 10:00"),
      returned_at: nil
    )

    get api_book_borrowings_path(@book, page: 1, per_page: 2), headers: bearer_headers_for(@librarian_user)

    body = JSON.parse(response.body)
    expect(body["borrowings"].size).to eq(2)
    expect(body["meta"]["total_count"]).to eq(3)
    expect(body["meta"]["total_pages"]).to eq(2)

    get api_book_borrowings_path(@book, page: 2, per_page: 2), headers: bearer_headers_for(@librarian_user)

    body = JSON.parse(response.body)
    expect(body["borrowings"].size).to eq(1)
    expect(body["meta"]["page"]).to eq(2)
  end
end
