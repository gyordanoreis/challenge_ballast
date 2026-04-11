# frozen_string_literal: true

class Member < ApplicationRecord
  has_one :user, as: :profile, dependent: :destroy
  has_many :borrowings, dependent: :destroy
end
