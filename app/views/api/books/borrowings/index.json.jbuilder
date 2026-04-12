# frozen_string_literal: true

json.array! @borrowings do |borrowing|
  json.id borrowing.id
  json.book_id borrowing.book_id
  json.member_email borrowing.member.user.email
  json.borrowed_at borrowing.borrowed_at
  json.due_date borrowing.due_date
end
