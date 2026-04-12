# frozen_string_literal: true

# Self-serve member signup: Member + User in one transaction.
class MemberRegistrationService
  RegistrationOutcome = Struct.new(:success, :user, :single_error_message, :validation_errors, keyword_init: true) do
    def success?
      success
    end
  end

  class << self
    def call(raw_email:, password:, password_confirmation:)
      new(
        raw_email: raw_email,
        password: password,
        password_confirmation: password_confirmation
      ).call
    end
  end

  def initialize(raw_email:, password:, password_confirmation:)
    @raw_email = raw_email
    @password = password
    @password_confirmation = password_confirmation
  end

  def call
    email = User.normalize_value_for(:email, @raw_email.to_s)
    if email.blank? || User.exists?(email: email)
      return RegistrationOutcome.new(
        success: false,
        user: nil,
        single_error_message: "An account with this email already exists.",
        validation_errors: nil
      )
    end

    user = nil
    ActiveRecord::Base.transaction do
      member = Member.create!
      user = User.create!(
        email: email,
        password: @password,
        password_confirmation: @password_confirmation,
        profile: member
      )
    end

    RegistrationOutcome.new(
      success: true,
      user: user,
      single_error_message: nil,
      validation_errors: nil
    )
  rescue ActiveRecord::RecordInvalid => e
    RegistrationOutcome.new(
      success: false,
      user: nil,
      single_error_message: nil,
      validation_errors: e.record.errors.full_messages
    )
  end
end
