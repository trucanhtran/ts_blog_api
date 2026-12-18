class PostSerializer < ActiveModel::Serializer
  attributes :id, :title, :content, :summary, :word_count, :published,
    :comments_count, :created_at, :updated_at

  belongs_to :user, key: :author, serializer: UserSerializer

  def summary
    object.content&.truncate(100)
  end

  def word_count
    object.content&.split&.length || 0
  end
end
