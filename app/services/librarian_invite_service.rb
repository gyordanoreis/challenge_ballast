# frozen_string_literal: true

# Creates an invited Librarian + User, sends password reset mail.
class LibrarianInviteService
  InviteOutcome = Struct.new(:success, :librarian, :user, :single_error_message, :validation_errors, keyword_init: true) do
    def success?
      success
    end
  end

  class << self
    def call(inviter:, raw_email:)
      new(inviter: inviter, raw_email: raw_email).call
    end
  end

  def initialize(inviter:, raw_email:)
    @inviter = inviter
    @raw_email = raw_email
  end

  def call
    email = User.normalize_value_for(:email, @raw_email.to_s)
    if email.blank? || User.exists?(email: email)
      return InviteOutcome.new(
        success: false,
        librarian: nil,
        user: nil,
        single_error_message: "Invalid or email already taken.",
        validation_errors: nil
      )
    end

    random_password = SecureRandom.hex(24)
    librarian = nil
    user = nil

    ActiveRecord::Base.transaction do
      librarian = Librarian.create!(invited_by: @inviter)
      user = User.create!(
        email: email,
        password: random_password,
        password_confirmation: random_password,
        profile: librarian
      )
    end

    PasswordsMailer.reset(user).deliver_now

    InviteOutcome.new(
      success: true,
      librarian: librarian,
      user: user,
      single_error_message: nil,
      validation_errors: nil
    )
  rescue ActiveRecord::RecordInvalid => e
    InviteOutcome.new(
      success: false,
      librarian: nil,
      user: nil,
      single_error_message: nil,
      validation_errors: e.record.errors.full_messages
    )
  end
end
