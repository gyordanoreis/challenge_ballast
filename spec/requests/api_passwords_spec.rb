# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API password reset (request + complete)", type: :request do
  include ActiveJob::TestHelper

  let(:password) { RequestSpecHelpers::DEFAULT_PASSWORD }
  let(:member) { Member.create! }
  let!(:user) do
    User.create!(
      email: "reset-flow@example.com",
      password: password,
      password_confirmation: password,
      profile: member
    )
  end

  it "accepts reset request and delivers reset email for an existing user" do
    expect do
      perform_enqueued_jobs do
        post api_passwords_path, params: { user: { email: user.email } }, as: :json
      end
    end.to change { ActionMailer::Base.deliveries.size }.by(1)

    expect(response).to have_http_status(:accepted)
  end

  it "accepts reset request for unknown email without sending mail" do
    expect do
      perform_enqueued_jobs do
        post api_passwords_path, params: { user: { email: "nope@example.com" } }, as: :json
      end
    end.not_to change { ActionMailer::Base.deliveries.size }

    expect(response).to have_http_status(:accepted)
  end

  it "updates password with valid token and invalidates existing sessions" do
    post api_session_path, params: { user: { email: user.email, password: password } }, as: :json
    old_token = JSON.parse(response.body)["token"]
    expect(old_token).to be_present

    new_password = "new-#{password}-secret"
    patch api_password_path(user.password_reset_token),
      params: { user: { password: new_password, password_confirmation: new_password } },
      as: :json

    expect(response).to have_http_status(:no_content)

    delete api_session_path, headers: { "Authorization" => "Bearer #{old_token}" }
    expect(response).to have_http_status(:unauthorized)

    post api_session_path,
      params: { user: { email: user.email, password: new_password } },
      as: :json
    expect(response).to have_http_status(:created)
  end

  it "rejects update with invalid token" do
    patch api_password_path("not-a-valid-token"),
      params: { user: { password: "x", password_confirmation: "x" } },
      as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(JSON.parse(response.body)["error"]).to eq("Invalid or expired password reset token.")
  end

  it "rejects update when password confirmation does not match" do
    patch api_password_path(user.password_reset_token),
      params: { user: { password: "one-password", password_confirmation: "other-password" } },
      as: :json

    expect(response).to have_http_status(:unprocessable_content)
    body = JSON.parse(response.body)
    expect(body["errors"]).to be_present
  end
end
