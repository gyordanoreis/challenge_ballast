# frozen_string_literal: true

require "rails_helper"

RSpec.describe SessionCreateService do
  let(:password) { "correct-horse-battery-staple" }
  let!(:user) do
    User.create!(
      email: "session-spec@example.com",
      password: password,
      password_confirmation: password,
      profile: Member.create!
    )
  end

  describe ".call" do
    it "returns success with user when credentials match" do
      outcome = described_class.call(raw_email: user.email, password: password)

      expect(outcome.success?).to be true
      expect(outcome.user).to eq(user)
      expect(outcome.single_error_message).to be_nil
    end

    it "returns failure when password is wrong" do
      outcome = described_class.call(raw_email: user.email, password: "wrong-password")

      expect(outcome.success?).to be false
      expect(outcome.user).to be_nil
      expect(outcome.single_error_message).to eq("Invalid email or password.")
    end

    it "returns failure when email is unknown" do
      outcome = described_class.call(raw_email: "nobody@example.com", password: password)

      expect(outcome.success?).to be false
      expect(outcome.single_error_message).to eq("Invalid email or password.")
    end

    it "returns failure when email is blank" do
      outcome = described_class.call(raw_email: "", password: password)

      expect(outcome.success?).to be false
      expect(outcome.single_error_message).to eq("Invalid email or password.")
    end

    it "normalizes email before lookup" do
      outcome = described_class.call(raw_email: "  SESSION-SPEC@EXAMPLE.COM  ", password: password)

      expect(outcome.success?).to be true
      expect(outcome.user).to eq(user)
    end
  end
end
