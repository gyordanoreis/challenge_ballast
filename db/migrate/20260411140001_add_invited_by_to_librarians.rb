# frozen_string_literal: true

class AddInvitedByToLibrarians < ActiveRecord::Migration[8.1]
  def change
    add_reference :librarians, :invited_by, foreign_key: { to_table: :librarians }, null: true
  end
end
