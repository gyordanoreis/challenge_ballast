# frozen_string_literal: true

json.books @books do |book|
  json.partial! "api/books/book", book: book
end
json.meta do
  json.page @pagination[:page]
  json.per_page @pagination[:per_page]
  json.total_count @pagination[:total_count]
  json.total_pages @pagination[:total_pages]
end
