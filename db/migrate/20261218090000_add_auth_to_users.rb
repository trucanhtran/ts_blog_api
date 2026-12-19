class AddAuthToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :username, :string
    add_column :users, :password_digest, :string

    # Backfill usernames for any existing rows: "<email local part>_<id>".
    execute <<~SQL.squish
      UPDATE users
      SET username = LEFT(REGEXP_REPLACE(LOWER(SPLIT_PART(email, '@', 1)), '[^a-z0-9_.]', '', 'g'), 20) || '_' || id
      WHERE username IS NULL
    SQL

    change_column_null :users, :username, false
    add_index :users, :username, unique: true
  end

  def down
    remove_index :users, :username
    remove_column :users, :password_digest
    remove_column :users, :username
  end
end
