class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      # SHA-256 hex digest of the bearer token; the raw token is never stored.
      t.string :token_digest, null: false
      t.string :ip_address
      t.string :user_agent
      t.datetime :last_used_at, null: false

      t.timestamps
    end

    add_index :sessions, :token_digest, unique: true
  end
end
