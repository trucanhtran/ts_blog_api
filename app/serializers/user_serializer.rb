# Public profile: safe to show to anyone.
class UserSerializer < ActiveModel::Serializer
  attributes :id, :username, :name, :bio, :avatar_url, :created_at

  # Avatars arrive with Active Storage uploads (Sprint 1).
  def avatar_url
    nil
  end
end
