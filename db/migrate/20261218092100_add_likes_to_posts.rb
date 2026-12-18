class AddLikesToPosts < ActiveRecord::Migration[8.1]
  def up
    add_column :posts, :likes_count, :integer, null: false, default: 0

    # One reaction of each kind per user and item: drop duplicates, then enforce it.
    execute <<~SQL.squish
      DELETE FROM reactions a USING reactions b
      WHERE a.id > b.id
        AND a.reactionable_type = b.reactionable_type
        AND a.reactionable_id = b.reactionable_id
        AND a.user_id = b.user_id
        AND a.kind = b.kind
    SQL
    remove_index :reactions, name: "index_reactions_on_reactable_user_kind"
    add_index :reactions, %i[reactionable_type reactionable_id user_id kind],
      unique: true, name: "index_reactions_on_reactable_user_kind"
    add_index :reactions, %i[user_id kind reactionable_type]

    execute <<~SQL.squish
      UPDATE posts SET likes_count = (
        SELECT COUNT(*) FROM reactions
        WHERE reactions.reactionable_type = 'Post' AND reactions.reactionable_id = posts.id AND reactions.kind = 'like'
      )
    SQL
  end

  def down
    remove_index :reactions, %i[user_id kind reactionable_type]
    remove_index :reactions, name: "index_reactions_on_reactable_user_kind"
    add_index :reactions, %i[reactionable_type reactionable_id user_id kind], name: "index_reactions_on_reactable_user_kind"
    remove_column :posts, :likes_count
  end
end
