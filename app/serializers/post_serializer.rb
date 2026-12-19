# A note as it appears in the feed. Options:
#   scope:     the signed-in user (or nil)
#   liked_ids: Set of post ids the user liked, preloaded for lists
class PostSerializer < ActiveModel::Serializer
  attributes :id, :title, :content, :summary, :word_count, :published, :topic, :cover,
    :likes_count, :liked, :saved, :comments_count, :created_at, :updated_at

  belongs_to :user, key: :author, serializer: UserSerializer

  def summary
    object.content&.truncate(100)
  end

  def word_count
    object.content&.split&.length || 0
  end

  def topic
    object.topic && { slug: object.topic.slug, name: object.topic.name }
  end

  def cover
    attachment = object.ordered_images.first
    attachment && image_json(attachment, :card)
  end

  def liked
    liked_ids = instance_options[:liked_ids]
    liked_ids ? liked_ids.include?(object.id) : object.liked_by?(scope)
  end

  # Collections arrive in a later sprint.
  def saved
    false
  end

  private

  # width/height are the original's (after EXIF rotation): the variant keeps its ratio.
  def image_json(attachment, variant)
    {
      url: Rails.application.routes.url_helpers.rails_representation_url(attachment.variant(variant)),
      width: attachment.blob.metadata["width"],
      height: attachment.blob.metadata["height"]
    }
  end
end
