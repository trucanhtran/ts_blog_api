class Post < ApplicationRecord
  belongs_to :user
  has_many :comments, dependent: :destroy
  has_many :reactions, as: :reactionable, dependent: :destroy

  scope :published, -> { where(published: true) }

  validates :title, presence: true, length: { maximum: 100 }
  validates :content, length: { maximum: 10_000 }

  def visible_to?(user)
    published? || (user.present? && user_id == user.id)
  end

  def editable_by?(user)
    user.present? && user_id == user.id
  end

  def removable_by?(user)
    editable_by?(user) || user&.admin?
  end
end
