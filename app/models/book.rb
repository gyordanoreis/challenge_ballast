# frozen_string_literal: true

class Book < ApplicationRecord
  has_many :borrowings, dependent: :restrict_with_exception

  validates :title, :author, :genre, :isbn, :total_copies, presence: true

  def available_copies
    [ total_copies - borrowings.active.count, 0 ].max
  end

  # Case-insensitive match on title, author, or genre (PostgreSQL ILIKE).
  def self.search(term)
    cleaned = term.to_s.strip
    return none if cleaned.blank?

    pattern = "%#{sanitize_sql_like(cleaned)}%"
    where("title ILIKE :pattern OR author ILIKE :pattern OR genre ILIKE :pattern", pattern: pattern)
  end
end
