# frozen_string_literal: true

json.borrowing_id borrowing.id
json.book_id borrowing.book_id
json.book_title borrowing.book.title
json.borrowed_at borrowing.borrowed_at
json.due_date borrowing.due_date
json.is_overdue borrowing.due_date < Time.current
