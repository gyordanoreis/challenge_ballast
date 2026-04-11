# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API session sign-in and sign-out", type: :request do
  before do
    @password = RequestSpecHelpers::DEFAULT_PASSWORD

    @librarian_profile = Librarian.create!
    @librarian_user = User.create!(
      email: "librarian@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @librarian_profile
    )

    @member_profile = Member.create!
    @member_user = User.create!(
      email: "member@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member_profile
    )
  end

  it "allows librarian to sign in with valid credentials" do
    post api_session_path, params: { user: { email: @librarian_user.email, password: @password } }, as: :json

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["token"]).to be_present
    expect(body["user"]["id"]).to eq(@librarian_user.id)
    expect(body["user"]["email"]).to eq("librarian@example.com")
    expect(body["user"]["profile_type"]).to eq("Librarian")
    expect(body["user"]["profile_id"]).to eq(@librarian_profile.id)
  end

  it "allows member to sign in with valid credentials" do
    post api_session_path, params: { user: { email: @member_user.email, password: @password } }, as: :json

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["token"]).to be_present
    expect(body["user"]["id"]).to eq(@member_user.id)
    expect(body["user"]["email"]).to eq("member@example.com")
    expect(body["user"]["profile_type"]).to eq("Member")
    expect(body["user"]["profile_id"]).to eq(@member_profile.id)
  end

  it "rejects librarian sign in with wrong password" do
    post api_session_path,
      params: { user: { email: @librarian_user.email, password: "wrong-password" } },
      as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body)["error"]).to eq("Invalid email or password.")
  end

  it "rejects member sign in with wrong password" do
    post api_session_path,
      params: { user: { email: @member_user.email, password: "wrong-password" } },
      as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body)["error"]).to eq("Invalid email or password.")
  end

  it "allows librarian to sign out with bearer token" do
    post api_session_path, params: { user: { email: @librarian_user.email, password: @password } }, as: :json
    token = JSON.parse(response.body)["token"]

    delete api_session_path, headers: { "Authorization" => "Bearer #{token}" }

    expect(response).to have_http_status(:no_content)
    expect(response.body).to be_empty
  end

  it "allows member to sign out with bearer token" do
    post api_session_path, params: { user: { email: @member_user.email, password: @password } }, as: :json
    token = JSON.parse(response.body)["token"]

    delete api_session_path, headers: { "Authorization" => "Bearer #{token}" }

    expect(response).to have_http_status(:no_content)
  end

  it "rejects sign out without authorization" do
    delete api_session_path

    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body)["error"]).to eq("Unauthorized")
  end

  it "rejects sign out with invalid bearer token" do
    delete api_session_path, headers: { "Authorization" => "Bearer not-a-real-token" }

    expect(response).to have_http_status(:unauthorized)
  end
end
