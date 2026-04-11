# frozen_string_literal: true

require "test_helper"

class BookTest < ActiveSupport::TestCase
  setup do
    @attrs = {
      title: "The Ruby Guide",
      author: "Jane Doe",
      genre: "Technical",
      isbn: "978-0-123456-78-9",
      total_copies: 3
    }
  end

  test "valid with all attributes" do
    book = Book.new(@attrs)
    assert book.valid?
    assert book.save
  end

  test "invalid without title" do
    book = Book.new(@attrs.merge(title: nil))
    assert_predicate book, :invalid?
    assert_includes book.errors[:title], "can't be blank"
  end

  test "invalid without author" do
    book = Book.new(@attrs.merge(author: ""))
    assert_predicate book, :invalid?
    assert_includes book.errors[:author], "can't be blank"
  end

  test "invalid without genre" do
    book = Book.new(@attrs.merge(genre: "   "))
    assert_predicate book, :invalid?
    assert_includes book.errors[:genre], "can't be blank"
  end

  test "invalid without isbn" do
    book = Book.new(@attrs.merge(isbn: nil))
    assert_predicate book, :invalid?
    assert_includes book.errors[:isbn], "can't be blank"
  end

  test "invalid without total_copies" do
    book = Book.new(@attrs.except(:total_copies))
    assert_predicate book, :invalid?
    assert_includes book.errors[:total_copies], "can't be blank"
  end

  test "total_copies may be zero" do
    book = Book.new(@attrs.merge(total_copies: 0))
    assert book.valid?
  end

  test ".search matches title case-insensitively" do
    Book.create!(@attrs)
    results = Book.search("ruby guide")
    assert_equal 1, results.count
    assert_equal "The Ruby Guide", results.first.title
  end

  test ".search matches author case-insensitively" do
    Book.create!(@attrs)
    results = Book.search("JANE DOE")
    assert_equal 1, results.count
  end

  test ".search matches genre case-insensitively" do
    Book.create!(@attrs)
    results = Book.search("technical")
    assert_equal 1, results.count
  end

  test ".search returns no rows for blank query" do
    Book.create!(@attrs)
    assert_empty Book.search("")
    assert_empty Book.search("   ")
  end
end
