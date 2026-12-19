class Reaction < ApplicationRecord
  KINDS = %w[like].freeze

  belongs_to :user, optional: true
  belongs_to :reactionable, polymorphic: true

  validates :kind, presence: true, inclusion: { in: KINDS }

  after_create { change_likes_count(+1) }
  after_destroy { change_likes_count(-1) }

  private

  def change_likes_count(by)
    return unless kind == "like" && reactionable_type == "Post"

    Post.update_counters(reactionable_id, likes_count: by)
  end
end
