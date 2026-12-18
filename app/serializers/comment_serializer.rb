class CommentSerializer < ActiveModel::Serializer
  attributes :id, :content, :post_id, :created_at, :updated_at

  # Null when the author has deleted their account.
  belongs_to :user, key: :author, serializer: UserSerializer
end
