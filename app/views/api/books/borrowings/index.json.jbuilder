# frozen_string_literal: true

json.borrowings @borrowings do |borrowing|
  json.id borrowing.id
  json.book_id borrowing.book_id
  json.member_email borrowing.member.user.email
  json.borrowed_at borrowing.borrowed_at
  json.due_date borrowing.due_date
end
json.meta do
  json.page @pagination[:page]
  json.per_page @pagination[:per_page]
  json.total_count @pagination[:total_count]
  json.total_pages @pagination[:total_pages]
end
