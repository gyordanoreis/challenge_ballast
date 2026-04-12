# frozen_string_literal: true

json.total_unique_books Book.count
json.total_books Book.sum(:total_copies)
json.total_borrowed_books Borrowing.active.count
json.books_due_today @books_due_today do |b|
  json.borrowing_id b.id
  json.book_id b.book_id
  json.book_title b.book.title
  json.member_id b.member_id
  json.member_email b.member.user.email
  json.due_date b.due_date
end
json.members_with_overdue_books @overdue_by_member.values do |rows|
  member = rows.first.member
  json.member_id member.id
  json.member_email member.user.email
  json.overdue_count rows.size
  json.overdue_borrowings rows do |b|
    json.borrowing_id b.id
    json.book_id b.book_id
    json.book_title b.book.title
    json.due_date b.due_date
  end
end
