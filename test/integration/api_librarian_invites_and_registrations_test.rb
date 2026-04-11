# frozen_string_literal: true

require "test_helper"

class ApiLibrarianInvitesAndRegistrationsTest < ActionDispatch::IntegrationTest
  setup do
    @password = "correct-horse-battery-staple"

    @inviter_profile = Librarian.create!
    @inviter_user = User.create!(
      email: "inviter@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @inviter_profile
    )

    @member_profile = Member.create!
    @member_user = User.create!(
      email: "existing-member@example.com",
      password: @password,
      password_confirmation: @password,
      profile: @member_profile
    )
  end

  test "librarian can invite another librarian with random password and reset email" do
    assert_difference "ActionMailer::Base.deliveries.size", 1 do
      post api_librarian_invites_path,
        params: { librarian_invite: { email: "new-librarian@example.com" } },
        headers: bearer_for(@inviter_user),
        as: :json
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "new-librarian@example.com", body["email"]
    assert_equal @inviter_profile.id, body["invited_by_id"]
    assert_equal "Password reset email sent.", body["message"]

    new_user = User.find_by!(email: "new-librarian@example.com")
    assert_equal "Librarian", new_user.profile_type
    assert_equal @inviter_profile.id, new_user.profile.invited_by_id

    mail = ActionMailer::Base.deliveries.last
    assert_equal "new-librarian@example.com", mail.to.first
    assert_match %r{/api/passwords/}, mail.body.encoded
  end

  test "member cannot invite librarians" do
    post api_librarian_invites_path,
      params: { librarian_invite: { email: "x@example.com" } },
      headers: bearer_for(@member_user),
      as: :json

    assert_response :forbidden
  end

  test "cannot invite duplicate email" do
    User.create!(
      email: "taken@example.com",
      password: @password,
      password_confirmation: @password,
      profile: Librarian.create!
    )

    assert_no_difference "ActionMailer::Base.deliveries.size" do
      post api_librarian_invites_path,
        params: { librarian_invite: { email: "taken@example.com" } },
        headers: bearer_for(@inviter_user),
        as: :json
    end

    assert_response :unprocessable_entity
  end

  test "member can self-register without invite" do
    post api_member_registration_path,
      params: {
        user: {
          email: "self-serve-member@example.com",
          password: @password,
          password_confirmation: @password
        }
      },
      as: :json

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "self-serve-member@example.com", body["user"]["email"]
    assert_equal "Member", body["user"]["profile_type"]
  end

  private
    def bearer_for(user)
      post api_session_path, params: { user: { email: user.email, password: @password } }, as: :json
      token = JSON.parse(response.body)["token"]
      { "Authorization" => "Bearer #{token}" }
    end
end
