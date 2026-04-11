# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API member self-registration and librarian invites", type: :request do
  before do
    @password = RequestSpecHelpers::DEFAULT_PASSWORD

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

  it "allows librarian to invite another librarian with random password and reset email" do
    expect do
      post api_librarian_invites_path,
        params: { librarian_invite: { email: "new-librarian@example.com" } },
        headers: bearer_headers_for(@inviter_user),
        as: :json
    end.to change { ActionMailer::Base.deliveries.size }.by(1)

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["email"]).to eq("new-librarian@example.com")
    expect(body["invited_by_id"]).to eq(@inviter_profile.id)
    expect(body["message"]).to eq("Password reset email sent.")

    new_user = User.find_by!(email: "new-librarian@example.com")
    expect(new_user.profile_type).to eq("Librarian")
    expect(new_user.profile.invited_by_id).to eq(@inviter_profile.id)

    mail = ActionMailer::Base.deliveries.last
    expect(mail.to.first).to eq("new-librarian@example.com")
    expect(mail.body.encoded).to match(%r{/api/passwords/})
  end

  it "forbids member from inviting librarians" do
    post api_librarian_invites_path,
      params: { librarian_invite: { email: "x@example.com" } },
      headers: bearer_headers_for(@member_user),
      as: :json

    expect(response).to have_http_status(:forbidden)
  end

  it "rejects invite for duplicate email" do
    User.create!(
      email: "taken@example.com",
      password: @password,
      password_confirmation: @password,
      profile: Librarian.create!
    )

    expect do
      post api_librarian_invites_path,
        params: { librarian_invite: { email: "taken@example.com" } },
        headers: bearer_headers_for(@inviter_user),
        as: :json
    end.not_to change { ActionMailer::Base.deliveries.size }

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "allows member to self-register without invite" do
    post api_member_registration_path,
      params: {
        user: {
          email: "self-serve-member@example.com",
          password: @password,
          password_confirmation: @password
        }
      },
      as: :json

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["user"]["email"]).to eq("self-serve-member@example.com")
    expect(body["user"]["profile_type"]).to eq("Member")
  end

  it "rejects member self-registration when email is already taken" do
    post api_member_registration_path,
      params: {
        user: {
          email: @member_user.email,
          password: @password,
          password_confirmation: @password
        }
      },
      as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(JSON.parse(response.body)["error"]).to eq("An account with this email already exists.")
  end
end
