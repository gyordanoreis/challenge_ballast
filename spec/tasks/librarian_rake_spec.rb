# frozen_string_literal: true

require "rails_helper"

RSpec.describe "librarian:bootstrap_first" do
  before { Rails.application.load_tasks }

  after do
    Rake::Task["librarian:bootstrap_first"].reenable
    ENV.delete("FIRST_LIBRARIAN_EMAIL")
    ENV.delete("FIRST_LIBRARIAN_PASSWORD")
  end

  it "creates the first librarian and user when env is set" do
    ENV["FIRST_LIBRARIAN_EMAIL"] = "first-rake@example.com"
    ENV["FIRST_LIBRARIAN_PASSWORD"] = "long-enough-secret"

    expect do
      Rake::Task["librarian:bootstrap_first"].invoke
    end.to change(Librarian, :count).by(1).and change(User, :count).by(1)

    user = User.find_by!(email: "first-rake@example.com")
    expect(user.profile).to be_a(Librarian)
    expect(user.profile.invited_by_id).to be_nil
  end

  it "aborts when a librarian already exists" do
    User.create!(
      email: "existing-librarian@example.com",
      password: "long-enough-secret",
      password_confirmation: "long-enough-secret",
      profile: Librarian.create!
    )
    ENV["FIRST_LIBRARIAN_EMAIL"] = "second@example.com"
    ENV["FIRST_LIBRARIAN_PASSWORD"] = "long-enough-secret"

    expect do
      expect { Rake::Task["librarian:bootstrap_first"].invoke }.to raise_error(SystemExit)
    end.not_to change(User, :count)
  end
end
