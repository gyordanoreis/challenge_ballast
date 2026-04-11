# frozen_string_literal: true

class Librarian < ApplicationRecord
  has_one :user, as: :profile, dependent: :destroy
end
