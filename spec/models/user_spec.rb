# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, type: :model do
  let(:member) { Member.create! }

  it "is invalid when password is shorter than 8 characters" do
    user = User.new(
      email: "short-pw@example.com",
      password: "short",
      password_confirmation: "short",
      profile: member
    )

    expect(user).not_to be_valid
    expect(user.errors[:password]).to include("is too short (minimum is 8 characters)")
  end

  it "is valid when password is at least 8 characters" do
    user = User.new(
      email: "ok-pw@example.com",
      password: "eightchr",
      password_confirmation: "eightchr",
      profile: member
    )

    expect(user).to be_valid
  end
end
