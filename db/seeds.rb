# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

if Rails.env.development?
  require "faker"

  SEED_EMAIL_DOMAIN = "example.dev"
  SEED_MEMBER_PREFIX = "seed-member-"
  SEED_LIBRARIAN_PREFIX = "seed-librarian-"
  SEED_PASSWORD = "seed-demo!"
  SEED_MEMBER_COUNT = 10
  SEED_LIBRARIAN_COUNT = 2
  SEED_BORROWING_TARGET = 48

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

  SEED_LIBRARIAN_COUNT.times do |i|
    email = "#{SEED_LIBRARIAN_PREFIX}#{i}@#{SEED_EMAIL_DOMAIN}"
    next if User.exists?(email: email)

    lib = Librarian.create!
    User.create!(
      email: email,
      password: SEED_PASSWORD,
      password_confirmation: SEED_PASSWORD,
      profile: lib
    )
  end

  SEED_MEMBER_COUNT.times do |i|
    email = "#{SEED_MEMBER_PREFIX}#{i}@#{SEED_EMAIL_DOMAIN}"
    next if User.exists?(email: email)

    member = Member.create!
    User.create!(
      email: email,
      password: SEED_PASSWORD,
      password_confirmation: SEED_PASSWORD,
      profile: member
    )
  end

  member_ids = Member.joins(:user).where("users.email LIKE ?", "#{SEED_MEMBER_PREFIX}%@#{SEED_EMAIL_DOMAIN}").pluck(:id)
  seed_members = Member.where(id: member_ids).to_a
  seed_librarian = Librarian.joins(:user).where("users.email LIKE ?", "#{SEED_LIBRARIAN_PREFIX}%@#{SEED_EMAIL_DOMAIN}").first
  books = Book.order(:id).to_a

  if seed_members.any? && books.any?
    existing_seed_borrowings = Borrowing.where(member_id: member_ids).count
    borrowings_to_add = SEED_BORROWING_TARGET - existing_seed_borrowings
    borrowings_to_add = 0 if borrowings_to_add.negative?

    attempts = 0
    max_attempts = borrowings_to_add * 30
    created_this_run = 0

    while created_this_run < borrowings_to_add && attempts < max_attempts
      attempts += 1
      member = seed_members.sample
      book = books.sample
      next if member.borrowings.active.exists?(book_id: book.id)
      next unless book.borrowings.active.count < book.total_copies

      begin
        borrowed_at = rand(1..90).days.ago
        borrowing = Borrowing.create!(member: member, book: book, borrowed_at: borrowed_at)
        created_this_run += 1

        if seed_librarian && rand < 0.38
          borrowing.update!(
            returned_at: Faker::Time.between(from: borrowing.borrowed_at, to: Time.zone.now),
            librarian: seed_librarian
          )
        end
      rescue ActiveRecord::RecordInvalid
        # rare race on availability — retry with another draw
      end
    end

    puts "Seed borrowings for demo members: #{Borrowing.where(member_id: member_ids).count} total (#{created_this_run} new this run)."
  end

  puts <<~MSG

    Demo logins (all use password: #{SEED_PASSWORD})
      Librarians: #{SEED_LIBRARIAN_COUNT.times.map { |i| "#{SEED_LIBRARIAN_PREFIX}#{i}@#{SEED_EMAIL_DOMAIN}" }.join(", ")}
      Members:    #{SEED_MEMBER_PREFIX}0..#{SEED_MEMBER_COUNT - 1}@#{SEED_EMAIL_DOMAIN}
  MSG
end
