# frozen_string_literal: true

require "rails_helper"

RSpec.describe Borrowing, type: :model do
  let(:member) { Member.create! }
  let(:book) do
    Book.create!(
      title: "T",
      author: "A",
      genre: "G",
      isbn: "978-1",
      total_copies: 1
    )
  end

  it "sets borrowed_at and due_date two weeks later on create" do
    t = Time.zone.parse("2026-03-01 10:00:00")
    travel_to t do
      b = Borrowing.create!(member: member, book: book)
      expect(b.borrowed_at).to eq(t)
      expect(b.due_date).to eq(t + 2.weeks)
    end
  end

  it "active scope excludes returned" do
    active = Borrowing.create!(member: member, book: book, returned_at: nil)
    returned = Borrowing.create!(
      member: Member.create!,
      book: Book.create!(title: "T2", author: "A", genre: "G", isbn: "978-2", total_copies: 1),
      returned_at: Time.current
    )

    ids = Borrowing.active.pluck(:id)
    expect(ids).to include(active.id)
    expect(ids).not_to include(returned.id)
  end

  it "overdue scope finds active loans past due" do
    overdue = Borrowing.create!(
      member: member,
      book: book,
      borrowed_at: 1.month.ago,
      due_date: 1.week.ago,
      returned_at: nil
    )
    Borrowing.create!(
      member: Member.create!,
      book: Book.create!(title: "T3", author: "A", genre: "G", isbn: "978-3", total_copies: 1),
      borrowed_at: 1.month.ago,
      due_date: 1.week.from_now,
      returned_at: nil
    )

    expect(Borrowing.overdue.pluck(:id)).to eq([ overdue.id ])
  end
end
