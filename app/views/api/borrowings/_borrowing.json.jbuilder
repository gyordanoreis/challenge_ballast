# frozen_string_literal: true

json.extract! borrowing,
  :id,
  :book_id,
  :member_id,
  :librarian_id,
  :borrowed_at,
  :due_date,
  :returned_at,
  :created_at,
  :updated_at
