# Public profile: safe to show to anyone.
class UserSerializer < ActiveModel::Serializer
  attributes :id, :username, :name, :bio, :avatar_url, :created_at

  # 256x256 square crop, or nil when the user has no avatar.
  def avatar_url
    return unless object.avatar.attached?

    Rails.application.routes.url_helpers.rails_representation_url(object.avatar.variant(:thumb))
  end
end
