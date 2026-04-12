# frozen_string_literal: true

require "rails_helper"

RSpec.describe Book, type: :model do
  let(:attrs) do
    {
      title: "The Ruby Guide",
      author: "Jane Doe",
      genre: "Technical",
      isbn: "978-0-123456-78-9",
      total_copies: 3
    }
  end

  it "is valid with all attributes" do
    book = Book.new(attrs)
    expect(book).to be_valid
    expect(book.save).to be true
  end

  it "is invalid without title" do
    book = Book.new(attrs.merge(title: nil))
    expect(book).not_to be_valid
    expect(book.errors[:title]).to include("can't be blank")
  end

  it "is invalid without author" do
    book = Book.new(attrs.merge(author: ""))
    expect(book).not_to be_valid
    expect(book.errors[:author]).to include("can't be blank")
  end

  it "is invalid without genre" do
    book = Book.new(attrs.merge(genre: "   "))
    expect(book).not_to be_valid
    expect(book.errors[:genre]).to include("can't be blank")
  end

  it "is invalid without isbn" do
    book = Book.new(attrs.merge(isbn: nil))
    expect(book).not_to be_valid
    expect(book.errors[:isbn]).to include("can't be blank")
  end

  it "is invalid without total_copies" do
    book = Book.new(attrs.except(:total_copies))
    expect(book).not_to be_valid
    expect(book.errors[:total_copies]).to include("can't be blank")
  end

  it "allows total_copies to be zero" do
    book = Book.new(attrs.merge(total_copies: 0))
    expect(book).to be_valid
  end

  describe "#available_copies" do
    it "returns total_copies minus active borrowings, floored at zero" do
      book = Book.create!(attrs.merge(total_copies: 3))
      member = Member.create!
      Borrowing.create!(
        member: member,
        book: book,
        borrowed_at: Time.current,
        due_date: 2.weeks.from_now,
        returned_at: nil
      )

      expect(book.available_copies).to eq(2)

      Borrowing.create!(
        member: Member.create!,
        book: book,
        borrowed_at: Time.current,
        due_date: 2.weeks.from_now,
        returned_at: Time.current
      )

      expect(book.reload.available_copies).to eq(2)
    end
  end

  describe ".search" do
    it "matches title case-insensitively" do
      Book.create!(attrs)
      results = Book.search("ruby guide")
      expect(results.count).to eq(1)
      expect(results.first.title).to eq("The Ruby Guide")
    end

    it "matches author case-insensitively" do
      Book.create!(attrs)
      results = Book.search("JANE DOE")
      expect(results.count).to eq(1)
    end

    it "matches genre case-insensitively" do
      Book.create!(attrs)
      results = Book.search("technical")
      expect(results.count).to eq(1)
    end

    it "returns no rows for blank query" do
      Book.create!(attrs)
      expect(Book.search("")).to be_empty
      expect(Book.search("   ")).to be_empty
    end
  end
end
