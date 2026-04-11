# frozen_string_literal: true

class CreateBorrowings < ActiveRecord::Migration[8.1]
  def change
    create_table :borrowings do |t|
      t.references :member, null: false, foreign_key: true
      t.references :book, null: false, foreign_key: true
      t.references :librarian, null: true, foreign_key: true

      t.datetime :borrowed_at, null: false
      t.datetime :due_date, null: false
      t.datetime :returned_at

      t.timestamps
    end

    add_index :borrowings, %i[member_id book_id],
      unique: true,
      where: "returned_at IS NULL",
      name: "index_borrowings_active_member_book_unique"
  end
end
