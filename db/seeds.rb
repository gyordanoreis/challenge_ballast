# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

if Rails.env.development?
  require "faker"

  target = 100
  needed = target - Book.count
  needed = 0 if needed.negative?

  needed.times do
    Book.create!(
      title: Faker::Book.title,
      author: Faker::Book.author,
      genre: Faker::Book.genre,
      isbn: "978-faker-#{SecureRandom.hex(6)}",
      total_copies: rand(1..25)
    )
  end

  puts "Books in database: #{Book.count} (#{needed} created this run)."
end
