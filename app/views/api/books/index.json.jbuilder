# frozen_string_literal: true

json.array! @books do |book|
  json.partial! "api/books/book", book: book
end
