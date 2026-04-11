# frozen_string_literal: true

# Signed opaque bearer tokens for API sessions (Rails 8 Session records).
module SessionToken
  module_function

  def encode(session_id)
    Rails.application.message_verifier(:api_session).generate(session_id)
  end

  def decode(token)
    Rails.application.message_verifier(:api_session).verify(token)
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    nil
  end
end
