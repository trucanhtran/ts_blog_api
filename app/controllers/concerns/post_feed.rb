# Lists of notes (home feed, search, profiles, likes) rendered with PostSerializer.
module PostFeed
  extend ActiveSupport::Concern

  private

  def feed_includes(scope)
    scope.includes(:topic, user: { avatar_attachment: :blob }, images_attachments: :blob)
  end

  # `liked` for every note in one query instead of one per card.
  def serialize_feed(posts)
    liked_ids = if current_user
      current_user.reactions.where(kind: "like", reactionable_type: "Post", reactionable_id: posts.map(&:id))
        .pluck(:reactionable_id).to_set
    else
      Set.new
    end

    serialize(posts, each_serializer: PostSerializer, scope: current_user, scope_name: :current_user, liked_ids: liked_ids)
  end
end
