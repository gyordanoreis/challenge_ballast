# frozen_string_literal: true

require "rails_helper"

RSpec.describe MemberRegistrationService do
  let(:password) { "correct-horse-battery-staple" }

  describe ".call" do
    it "returns success with a new member user" do
      outcome = described_class.call(
        raw_email: "new-member-service@example.com",
        password: password,
        password_confirmation: password
      )

      expect(outcome.success?).to be true
      expect(outcome.user).to be_persisted
      expect(outcome.user.email).to eq("new-member-service@example.com")
      expect(outcome.user.profile_type).to eq("Member")
      expect(outcome.single_error_message).to be_nil
      expect(outcome.validation_errors).to be_nil
    end

    it "returns failure when email is already taken" do
      User.create!(
        email: "taken-service@example.com",
        password: password,
        password_confirmation: password,
        profile: Member.create!
      )

      outcome = described_class.call(
        raw_email: "taken-service@example.com",
        password: password,
        password_confirmation: password
      )

      expect(outcome.success?).to be false
      expect(outcome.user).to be_nil
      expect(outcome.single_error_message).to eq("An account with this email already exists.")
    end

    it "returns failure when email is blank after normalization" do
      outcome = described_class.call(
        raw_email: "   ",
        password: password,
        password_confirmation: password
      )

      expect(outcome.success?).to be false
      expect(outcome.single_error_message).to eq("An account with this email already exists.")
    end

    it "returns validation errors when password confirmation does not match" do
      outcome = described_class.call(
        raw_email: "mismatch-service@example.com",
        password: password,
        password_confirmation: "other-password"
      )

      expect(outcome.success?).to be false
      expect(outcome.validation_errors).to be_present
    end
  end
end
