# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API borrowings (member borrow, librarian mark returned)", type: :request do
  before do
    @password = RequestSpecHelpers::DEFAULT_PASSWORD

    @librarian = Librarian.create!
    @librarian_user = User.create!(
      email: "lib-borrow@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @librarian
    )

    @member = Member.create!
    @member_user = User.create!(
      email: "mem-borrow@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member
    )

    @book = Book.create!(
      title: "Borrowable",
      author: "Author",
      genre: "Fiction",
      isbn: "978-borrow-001",
      total_copies: 2
    )

    @single_copy = Book.create!(
      title: "Only One",
      author: "Author",
      genre: "Fiction",
      isbn: "978-borrow-002",
      total_copies: 1
    )
  end

  it "allows member to borrow when copies are available" do
    post api_borrowings_path,
      params: { borrowing: { book_id: @book.id } },
      headers: bearer_headers_for(@member_user),
      as: :json

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["book_id"]).to eq(@book.id)
    expect(body["member_id"]).to eq(@member.id)
    expect(body["librarian_id"]).to be_nil
    expect(body["borrowed_at"]).to be_present
    expect(body["due_date"]).to be_present
    expect(body["returned_at"]).to be_nil
  end

  it "rejects second borrow of same book while active loan exists" do
    Borrowing.create!(member: @member, book: @book, borrowed_at: Time.current, due_date: Borrowing.loan_period_days.days.from_now)

    post api_borrowings_path,
      params: { borrowing: { book_id: @book.id } },
      headers: bearer_headers_for(@member_user),
      as: :json

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "sets due date loan_period_days after borrowed_at" do
    book = Book.create!(
      title: "DueDate Book",
      author: "Author",
      genre: "Fiction",
      isbn: "978-due-date-1",
      total_copies: 2
    )
    borrowed = Time.zone.parse("2026-01-10 12:00:00")
    travel_to borrowed do
      post api_borrowings_path,
        params: { borrowing: { book_id: book.id } },
        headers: bearer_headers_for(@member_user),
        as: :json
    end

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    due = Time.zone.parse(body["due_date"])
    due_day = borrowed.to_date + Borrowing.loan_period_days
    expect(due).to be_within(0.001.seconds).of(due_day.in_time_zone.end_of_day)
  end

  it "rejects borrow when all copies are checked out" do
    Borrowing.create!(member: @member, book: @single_copy, borrowed_at: Time.current, due_date: Borrowing.loan_period_days.days.from_now)

    other = Member.create!
    other_user = User.create!(
      email: "other-mem@example.com",
      password: @password,
      password_confirmation: @password,
      profile: other
    )

    post api_borrowings_path,
      params: { borrowing: { book_id: @single_copy.id } },
      headers: bearer_headers_for(other_user),
      as: :json

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "allows librarian to mark a borrowing as returned" do
    borrowing = Borrowing.create!(
      member: @member,
      book: @book,
      borrowed_at: Time.current,
      due_date: Borrowing.loan_period_days.days.from_now
    )

    patch mark_returned_api_borrowing_path(borrowing),
      headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["returned_at"]).to be_present
    expect(body["librarian_id"]).to eq(@librarian.id)
    borrowing.reload
    expect(borrowing).to be_returned
    expect(borrowing.librarian_id).to eq(@librarian.id)
  end

  it "forbids member from marking returned" do
    borrowing = Borrowing.create!(
      member: @member,
      book: @book,
      borrowed_at: Time.current,
      due_date: Borrowing.loan_period_days.days.from_now
    )

    patch mark_returned_api_borrowing_path(borrowing),
      headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:forbidden)
    expect(borrowing.reload.returned_at).to be_nil
  end

  it "returns not found when librarian marks already-returned borrowing" do
    borrowing = Borrowing.create!(
      member: @member,
      book: @book,
      borrowed_at: 3.weeks.ago,
      due_date: 1.week.ago,
      returned_at: 1.day.ago
    )

    patch mark_returned_api_borrowing_path(borrowing),
      headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:not_found)
  end
end
