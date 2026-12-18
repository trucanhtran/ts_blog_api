class Reaction < ApplicationRecord
  KINDS = %w[like].freeze

  belongs_to :user, optional: true
  belongs_to :reactionable, polymorphic: true

  validates :kind, presence: true, inclusion: { in: KINDS }
end
