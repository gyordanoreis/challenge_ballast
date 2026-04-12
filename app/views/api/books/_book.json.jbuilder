# frozen_string_literal: true

json.extract! book, :id, :title, :author, :genre, :isbn, :total_copies, :created_at, :updated_at

if local_assigns[:include_available_copies]
  json.available_copies book.available_copies
end
