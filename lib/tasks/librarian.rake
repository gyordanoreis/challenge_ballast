# frozen_string_literal: true

namespace :librarian do
  desc <<~DESC.squish
    Create the first Librarian + User (invited_by is nil).
    Requires FIRST_LIBRARIAN_EMAIL and FIRST_LIBRARIAN_PASSWORD.
    Aborts if any librarian already exists. Does not send email.
  DESC
  task bootstrap_first: :environment do
    if Librarian.exists?
      abort "A librarian already exists. Invite others with POST /api/librarian_invites (librarian only)."
    end

    email = ENV["FIRST_LIBRARIAN_EMAIL"].presence
    password = ENV["FIRST_LIBRARIAN_PASSWORD"].presence

    unless email && password
      abort "Set FIRST_LIBRARIAN_EMAIL and FIRST_LIBRARIAN_PASSWORD, then run again."
    end

    if password.length < 8
      abort "FIRST_LIBRARIAN_PASSWORD must be at least 8 characters."
    end

    librarian = nil
    user = nil

    ActiveRecord::Base.transaction do
      librarian = Librarian.create!(invited_by: nil)
      user = User.create!(
        email: email,
        password: password,
        password_confirmation: password,
        profile: librarian
      )
    end

    puts "Created first librarian: user id #{user.id}, librarian id #{librarian.id}, email #{user.email}."
  rescue ActiveRecord::RecordInvalid => e
    abort e.record.errors.full_messages.join("; ")
  end
end
