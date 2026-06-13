class MakeUsersEmailIndexUnique < ActiveRecord::Migration[6.1]
  def up
    add_index "spree_users", ["email"], name: "email_idx_unique", unique: true
  end

  def down
    remove_index "spree_users", name: "email_idx_unique"
  end
end
