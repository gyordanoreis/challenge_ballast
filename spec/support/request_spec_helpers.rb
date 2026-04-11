# frozen_string_literal: true

module RequestSpecHelpers
  DEFAULT_PASSWORD = "correct-horse-battery-staple"

  def bearer_headers_for(user, password: DEFAULT_PASSWORD)
    post api_session_path, params: { user: { email: user.email, password: password } }, as: :json
    token = JSON.parse(response.body)["token"]
    { "Authorization" => "Bearer #{token}" }
  end
end
