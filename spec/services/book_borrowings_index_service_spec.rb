# frozen_string_literal: true

require "rails_helper"

RSpec.describe BookBorrowingsIndexService do
  let(:password) { "correct-horse-battery-staple" }

  let(:book) do
    Book.create!(
      title: "Shared Book",
      author: "Author",
      genre: "Fiction",
      isbn: "978-service-book-1",
      total_copies: 5
    )
  end

  let(:member_one) { Member.create! }
  let(:member_two) { Member.create! }

  let(:user_one) do
    User.create!(
      email: "member-one-svc@example.com",
      password: password,
      password_confirmation: password,
      profile: member_one
    )
  end

  let(:user_two) do
    User.create!(
      email: "member-two-svc@example.com",
      password: password,
      password_confirmation: password,
      profile: member_two
    )
  end

  let(:librarian) { Librarian.create! }
  let(:librarian_user) do
    User.create!(
      email: "lib-svc@example.com",
      password: password,
      password_confirmation: password,
      profile: librarian
    )
  end

  let!(:borrowing_one) do
    Borrowing.create!(
      member: member_one,
      book: book,
      borrowed_at: Time.zone.parse("2026-05-01 10:00"),
      due_date: Time.zone.parse("2026-05-15 10:00"),
      returned_at: nil
    )
  end

  let!(:borrowing_two) do
    Borrowing.create!(
      member: member_two,
      book: book,
      borrowed_at: Time.zone.parse("2026-05-02 10:00"),
      due_date: Time.zone.parse("2026-05-16 10:00"),
      returned_at: nil
    )
  end

  it "returns all borrowings for the book when user is a librarian" do
    outcome = described_class.call(book: book, user: librarian_user, scope: nil)

    expect(outcome).to be_success
    expect(outcome.borrowings.pluck(:id).sort).to eq([ borrowing_one.id, borrowing_two.id ].sort)
  end

  it "returns only the member's borrowings when user is a member" do
    outcome = described_class.call(book: book, user: user_one, scope: nil)

    expect(outcome).to be_success
    expect(outcome.borrowings.pluck(:id)).to eq([ borrowing_one.id ])
  end

  it "applies active scope excluding returned loans" do
    other_member = Member.create!
    returned = Borrowing.create!(
      member: other_member,
      book: book,
      borrowed_at: 2.months.ago,
      due_date: 1.month.ago,
      returned_at: 1.week.ago
    )

    outcome_lib = described_class.call(book: book, user: librarian_user, scope: "active")
    expect(outcome_lib.borrowings.pluck(:id).sort).to eq([ borrowing_one.id, borrowing_two.id ].sort)
    expect(outcome_lib.borrowings.pluck(:id)).not_to include(returned.id)

    outcome_mem = described_class.call(book: book, user: user_one, scope: "active")
    expect(outcome_mem.borrowings.pluck(:id)).to eq([ borrowing_one.id ])
  end

  it "applies overdue scope to active loans past due_date" do
    travel_to Time.zone.parse("2026-06-10 12:00:00") do
      od_book = Book.create!(
        title: "Overdue Only",
        author: "A",
        genre: "G",
        isbn: "978-overdue-svc-1",
        total_copies: 2
      )
      overdue = Borrowing.create!(
        member: member_one,
        book: od_book,
        borrowed_at: Time.zone.parse("2026-05-01 10:00"),
        due_date: Time.zone.parse("2026-06-01 10:00"),
        returned_at: nil
      )
      Borrowing.create!(
        member: member_two,
        book: od_book,
        borrowed_at: Time.zone.parse("2026-05-01 10:00"),
        due_date: Time.zone.parse("2026-06-15 10:00"),
        returned_at: nil
      )

      outcome = described_class.call(book: od_book, user: librarian_user, scope: "overdue")
      expect(outcome.borrowings.pluck(:id)).to eq([ overdue.id ])
    end
  end

  it "applies due_today scope" do
    travel_to Time.zone.parse("2026-07-20 14:00:00") do
      dt_book = Book.create!(
        title: "Due Today Only",
        author: "A",
        genre: "G",
        isbn: "978-due-today-svc-1",
        total_copies: 2
      )
      due_today_borrowing = Borrowing.create!(
        member: member_one,
        book: dt_book,
        borrowed_at: Time.zone.parse("2026-07-19 10:00"),
        due_date: Time.zone.parse("2026-07-20 18:00"),
        returned_at: nil
      )

      outcome = described_class.call(book: dt_book, user: librarian_user, scope: "due_today")
      expect(outcome.borrowings.pluck(:id)).to eq([ due_today_borrowing.id ])
    end
  end

  it "excludes returned loans from due_today" do
    travel_to Time.zone.parse("2026-08-01 12:00:00") do
      dt_book = Book.create!(
        title: "Returned Due Today",
        author: "A",
        genre: "G",
        isbn: "978-due-today-ret-1",
        total_copies: 2
      )
      Borrowing.create!(
        member: member_one,
        book: dt_book,
        borrowed_at: Time.zone.parse("2026-07-25 10:00"),
        due_date: Time.zone.parse("2026-08-01 10:00"),
        returned_at: Time.zone.parse("2026-08-01 09:00")
      )

      outcome = described_class.call(book: dt_book, user: librarian_user, scope: "due_today")
      expect(outcome.borrowings).to be_empty
    end
  end

  it "returns invalid_scope outcome for unknown scope" do
    outcome = described_class.call(book: book, user: librarian_user, scope: "unknown")

    expect(outcome).not_to be_success
    expect(outcome.borrowings).to be_nil
    expect(outcome.error).to eq(:invalid_scope)
  end
end
