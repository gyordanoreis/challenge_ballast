# frozen_string_literal: true

class Librarian < ApplicationRecord
  has_one :user, as: :profile, dependent: :destroy
  has_many :borrowings, dependent: :nullify

  belongs_to :invited_by, class_name: "Librarian", optional: true, inverse_of: :invited_librarians
  has_many :invited_librarians, class_name: "Librarian", foreign_key: :invited_by_id,
    inverse_of: :invited_by, dependent: :nullify
end
