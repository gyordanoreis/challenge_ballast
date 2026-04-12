# frozen_string_literal: true

require "rails_helper"

RSpec.describe LibrarianInviteService do
  let(:password) { "correct-horse-battery-staple" }
  let(:inviter) { Librarian.create! }

  describe ".call" do
    it "returns success, creates librarian and user, and sends reset email" do
      outcome = nil
      expect do
        outcome = described_class.call(inviter: inviter, raw_email: "invited-service@example.com")
      end.to change { ActionMailer::Base.deliveries.size }.by(1)

      expect(outcome.success?).to be true
      expect(outcome.librarian).to be_persisted
      expect(outcome.user).to be_persisted
      expect(outcome.user.email).to eq("invited-service@example.com")
      expect(outcome.user.profile_type).to eq("Librarian")
      expect(outcome.librarian.invited_by_id).to eq(inviter.id)
      expect(outcome.single_error_message).to be_nil
      expect(outcome.validation_errors).to be_nil

      mail = ActionMailer::Base.deliveries.last
      expect(mail.to).to include("invited-service@example.com")
    end

    it "returns failure when email is already taken" do
      User.create!(
        email: "existing-invite@example.com",
        password: password,
        password_confirmation: password,
        profile: Librarian.create!
      )

      outcome = nil
      expect do
        outcome = described_class.call(inviter: inviter, raw_email: "existing-invite@example.com")
      end.not_to change { ActionMailer::Base.deliveries.size }

      expect(outcome.success?).to be false
      expect(outcome.librarian).to be_nil
      expect(outcome.user).to be_nil
      expect(outcome.single_error_message).to eq("Invalid or email already taken.")
    end

    it "returns failure when email is blank after normalization" do
      outcome = described_class.call(inviter: inviter, raw_email: "   ")

      expect(outcome.success?).to be false
      expect(outcome.single_error_message).to eq("Invalid or email already taken.")
    end

    it "returns validation errors when librarian creation raises RecordInvalid" do
      inviter_record = Librarian.create!
      invalid = Librarian.new
      invalid.errors.add(:base, "Simulated failure")

      allow(Librarian).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(invalid))

      outcome = described_class.call(inviter: inviter_record, raw_email: "would-be-valid@example.com")

      expect(outcome.success?).to be false
      expect(outcome.validation_errors).to include("Simulated failure")
    end
  end
end
