# frozen_string_literal: true

class CreateLibrarians < ActiveRecord::Migration[8.1]
  def change
    create_table :librarians do |t|
      t.timestamps
    end
  end
end
