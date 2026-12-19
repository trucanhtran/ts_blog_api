class Comment < ApplicationRecord
  belongs_to :post, counter_cache: true
  belongs_to :user
  has_many :reactions, as: :reactionable, dependent: :delete_all

  validates :content, presence: true, length: { maximum: 2_000 }

  def editable_by?(user)
    user.present? && user_id == user.id
  end

  # The comment's author, the note's author or an admin.
  def removable_by?(user)
    return false if user.blank?

    editable_by?(user) || post.user_id == user.id || user.admin?
  end
end
