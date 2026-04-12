# frozen_string_literal: true

# Resolves email + password to an authenticated User (or not).
class SessionCreateService
  Outcome = Struct.new(:success, :user, :single_error_message, keyword_init: true) do
    def success?
      success
    end
  end

  class << self
    def call(raw_email:, password:)
      new(raw_email: raw_email, password: password).call
    end
  end

  def initialize(raw_email:, password:)
    @raw_email = raw_email
    @password = password
  end

  def call
    email = normalize_email(@raw_email)
    user = email.present? && User.authenticate_by(email: email, password: @password)

    if user
      Outcome.new(success: true, user: user, single_error_message: nil)
    else
      Outcome.new(success: false, user: nil, single_error_message: "Invalid email or password.")
    end
  end

  private
    def normalize_email(raw)
      return if raw.blank?

      User.normalize_value_for(:email, raw)
    end
end
