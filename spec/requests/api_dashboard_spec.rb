# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API librarian and member dashboards", type: :request do
  before do
    @password = RequestSpecHelpers::DEFAULT_PASSWORD

    @librarian = Librarian.create!
    @librarian_user = User.create!(
      email: "dash-lib@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @librarian
    )

    @member = Member.create!
    @member_user = User.create!(
      email: "dash-mem@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member
    )

    @book = Book.create!(
      title: "Dash Book",
      author: "A",
      genre: "G",
      isbn: "978-dash-1",
      total_copies: 5
    )
  end

  it "returns librarian totals, due today, and members with overdue" do
    b2 = Book.create!(title: "B2", author: "A", genre: "G", isbn: "978-dash-2", total_copies: 1)

    travel_to Time.zone.parse("2026-06-15 12:00:00") do
      Borrowing.create!(
        member: @member,
        book: @book,
        borrowed_at: 2.weeks.ago,
        due_date: Time.zone.today.end_of_day
      )
      Borrowing.create!(
        member: @member,
        book: b2,
        borrowed_at: 4.weeks.ago,
        due_date: 1.week.ago
      )

      get api_librarian_dashboard_path, headers: bearer_headers_for(@librarian_user)
    end

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["total_unique_books"]).to eq(2)
    expect(body["total_books"]).to eq(6)
    expect(body["total_borrowed_books"]).to eq(2)
    expect(body["books_due_today"].size).to eq(1)
    expect(body["books_due_today"].first["book_title"]).to eq("Dash Book")
    expect(body["books_due_today"].first["member_email"]).to eq("dash-mem@example.com")

    overdue_members = body["members_with_overdue_books"]
    expect(overdue_members.size).to eq(1)
    expect(overdue_members.first["member_id"]).to eq(@member.id)
    expect(overdue_members.first["overdue_count"]).to eq(1)
  end

  it "returns member borrowings with due dates and overdue subset" do
    overdue_book = Book.create!(title: "Late", author: "A", genre: "G", isbn: "978-dash-3", total_copies: 2)

    travel_to Time.zone.parse("2026-06-20 12:00:00") do
      Borrowing.create!(
        member: @member,
        book: @book,
        borrowed_at: 1.week.ago,
        due_date: 1.day.from_now
      )
      Borrowing.create!(
        member: @member,
        book: overdue_book,
        borrowed_at: 1.month.ago,
        due_date: 1.week.ago
      )

      get api_member_dashboard_path, headers: bearer_headers_for(@member_user)
    end

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["borrowings"].size).to eq(2)
    overdue = body["overdue_borrowings"]
    expect(overdue.size).to eq(1)
    expect(overdue.first["is_overdue"]).to be true
    expect(overdue.first["book_title"]).to eq("Late")
  end

  it "includes returned_borrowings for past returns" do
    travel_to Time.zone.parse("2026-06-01 12:00:00") do
      Borrowing.create!(
        member: @member,
        book: @book,
        borrowed_at: 2.weeks.ago,
        due_date: 1.week.ago,
        returned_at: 3.days.ago
      )
      Borrowing.create!(
        member: @member,
        book: Book.create!(title: "Still Out", author: "A", genre: "G", isbn: "978-dash-ret-1", total_copies: 2),
        borrowed_at: 1.day.ago,
        due_date: 2.weeks.from_now,
        returned_at: nil
      )

      get api_member_dashboard_path, headers: bearer_headers_for(@member_user)
    end

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["borrowings"].size).to eq(1)
    expect(body["borrowings"].first["book_title"]).to eq("Still Out")

    returned = body["returned_borrowings"]
    expect(returned.size).to eq(1)
    expect(returned.first["book_title"]).to eq("Dash Book")
    expect(returned.first["returned_at"]).to be_present
    expect(returned.first["is_overdue"]).to be false
  end

  it "forbids member from librarian dashboard" do
    get api_librarian_dashboard_path, headers: bearer_headers_for(@member_user)

    expect(response).to have_http_status(:forbidden)
  end

  it "forbids librarian from member dashboard" do
    get api_member_dashboard_path, headers: bearer_headers_for(@librarian_user)

    expect(response).to have_http_status(:forbidden)
  end
end
