class AddUserToPostsAndComments < ActiveRecord::Migration[8.1]
  def change
    # Nullable at the database level so existing rows survive; the models
    # require an author for every new record.
    add_reference :posts, :user, foreign_key: true, null: true
    add_reference :comments, :user, foreign_key: true, null: true

    add_column :posts, :comments_count, :integer, null: false, default: 0

    # A note is public unless it is saved as a draft.
    change_column_default :posts, :published, from: nil, to: true
    up_only do
      execute "UPDATE posts SET published = TRUE WHERE published IS NULL"
      execute <<~SQL.squish
        UPDATE posts
        SET comments_count = (SELECT COUNT(*) FROM comments WHERE comments.post_id = posts.id)
      SQL
    end
    change_column_null :posts, :published, false

    # Comments now belong to a user instead of a free-text author name.
    remove_column :comments, :author, :string
  end
end
