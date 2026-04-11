# frozen_string_literal: true

require "test_helper"

class ApiAuthenticationTest < ActionDispatch::IntegrationTest
  setup do
    @password = "correct-horse-battery-staple"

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

  test "librarian signs in with valid credentials" do
    post api_session_path, params: { user: { email: @librarian_user.email, password: @password } }, as: :json

    assert_response :created
    body = JSON.parse(response.body)
    assert body["token"].present?
    assert_equal @librarian_user.id, body["user"]["id"]
    assert_equal "librarian@example.com", body["user"]["email"]
    assert_equal "Librarian", body["user"]["profile_type"]
    assert_equal @librarian_profile.id, body["user"]["profile_id"]
  end

  test "member signs in with valid credentials" do
    post api_session_path, params: { user: { email: @member_user.email, password: @password } }, as: :json

    assert_response :created
    body = JSON.parse(response.body)
    assert body["token"].present?
    assert_equal @member_user.id, body["user"]["id"]
    assert_equal "member@example.com", body["user"]["email"]
    assert_equal "Member", body["user"]["profile_type"]
    assert_equal @member_profile.id, body["user"]["profile_id"]
  end

  test "librarian sign in rejects wrong password" do
    post api_session_path,
      params: { user: { email: @librarian_user.email, password: "wrong-password" } },
      as: :json

    assert_response :unauthorized
    assert_equal "Invalid email or password.", JSON.parse(response.body)["error"]
  end

  test "member sign in rejects wrong password" do
    post api_session_path,
      params: { user: { email: @member_user.email, password: "wrong-password" } },
      as: :json

    assert_response :unauthorized
    assert_equal "Invalid email or password.", JSON.parse(response.body)["error"]
  end

  test "librarian can sign out with bearer token" do
    post api_session_path, params: { user: { email: @librarian_user.email, password: @password } }, as: :json
    token = JSON.parse(response.body)["token"]

    delete api_session_path, headers: { "Authorization" => "Bearer #{token}" }

    assert_response :no_content
    assert_empty response.body
  end

  test "member can sign out with bearer token" do
    post api_session_path, params: { user: { email: @member_user.email, password: @password } }, as: :json
    token = JSON.parse(response.body)["token"]

    delete api_session_path, headers: { "Authorization" => "Bearer #{token}" }

    assert_response :no_content
  end

  test "sign out without authorization is rejected" do
    delete api_session_path

    assert_response :unauthorized
    assert_equal "Unauthorized", JSON.parse(response.body)["error"]
  end

  test "sign out with invalid bearer token is rejected" do
    delete api_session_path, headers: { "Authorization" => "Bearer not-a-real-token" }

    assert_response :unauthorized
  end
end
