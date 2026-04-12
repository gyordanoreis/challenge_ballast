# frozen_string_literal: true

json.librarian_id @librarian.id
json.user_id @user.id
json.email @user.email
json.invited_by_id @librarian.invited_by_id
json.message "Password reset email sent."
