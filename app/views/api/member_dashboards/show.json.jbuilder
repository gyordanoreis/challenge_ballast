# frozen_string_literal: true

json.borrowings @active_borrowings do |borrowing|
  json.partial! "api/member_dashboards/member_borrowing", borrowing: borrowing
end
json.overdue_borrowings @active_borrowings.select { |b| b.due_date < Time.current } do |borrowing|
  json.partial! "api/member_dashboards/member_borrowing", borrowing: borrowing
end
json.returned_borrowings @returned_borrowings do |borrowing|
  json.partial! "api/member_dashboards/member_borrowing", borrowing: borrowing
end
