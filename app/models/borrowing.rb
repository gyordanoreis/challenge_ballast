# frozen_string_literal: true

class Borrowing < ApplicationRecord
  belongs_to :member
  belongs_to :book
  belongs_to :librarian, optional: true # set when a librarian marks the loan returned

  validates :due_date, presence: true
  validates :borrowed_at, presence: true

  before_validation :set_borrow_and_due_dates, on: :create

  validate :book_must_have_available_copy, on: :create
  validate :member_must_not_have_active_loan_for_book, on: :create

  scope :overdue, -> { where(returned_at: nil).where("due_date < ?", Time.current) }
  scope :active, -> { where(returned_at: nil) }
  scope :due_today, -> { active.where(due_date: Time.zone.today.all_day) }

  # Number of days after borrowed_at until due_date for new loans.
  # Set BORROWING_LOAN_PERIOD_DAYS (positive integer). Invalid or missing values default to 14.
  def self.loan_period_days
    days = Integer(ENV.fetch("BORROWING_LOAN_PERIOD_DAYS", "14"), exception: false)
    days&.positive? ? days : 14
  end

  def returned?
    returned_at.present?
  end

  private
    def set_borrow_and_due_dates
      self.borrowed_at ||= Time.current
      self.due_date ||= Borrowing.loan_period_days.days.after(borrowed_at)
    end

    def book_must_have_available_copy
      return unless book

      active_count = book.borrowings.active.count
      return if active_count < book.total_copies

      errors.add(:book, "has no copies available to borrow")
    end

    def member_must_not_have_active_loan_for_book
      return unless member && book_id.present?

      return unless member.borrowings.active.exists?(book_id: book_id)

      errors.add(:base, "You already have an active loan for this book.")
    end
end
