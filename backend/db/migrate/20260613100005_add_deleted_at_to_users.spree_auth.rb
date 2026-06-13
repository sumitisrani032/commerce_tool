class AddDeletedAtToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :spree_users, :deleted_at, :datetime
    add_index :spree_users, :deleted_at
  end
end
