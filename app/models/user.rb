class User < ApplicationRecord
  USERNAME_FORMAT = /\A[a-z0-9_.]+\z/
  AVATAR_VARIANT = { resize_to_fill: [ 256, 256 ] }.freeze

  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :comments, dependent: :nullify
  has_many :reactions, dependent: :nullify
  has_one_attached :avatar do |attachable|
    attachable.variant :thumb, **AVATAR_VARIANT
  end

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :username, with: ->(username) { username.strip.downcase }

  validates :name, presence: true, length: { maximum: 50 }
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :username, presence: true, uniqueness: true, length: { in: 3..30 },
    format: { with: USERNAME_FORMAT, message: "may only contain letters, numbers, underscores and dots" }
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
  validates :bio, length: { maximum: 300 }
  validate :new_avatar_is_usable, if: -> { @new_avatar_blob }

  # Matches name or username, ignoring case and accents ("linh an" finds "Linh Ân").
  scope :search, ->(query) {
    Search.terms(query).reduce(all) do |scope, term|
      scope.where("unaccent(users.name) ILIKE unaccent(:q) OR users.username ILIKE :q", q: "%#{term}%")
    end
  }

  # Replace the avatar with this blob (from POST /uploads), or remove it with nil.
  # Applied on save, after validation.
  def avatar_blob=(blob)
    @new_avatar_blob = blob
    self.avatar = blob
  end

  # Published notes and the likes they have received, for the profile header.
  def profile_stats
    published = posts.published
    { posts_count: published.count, likes_count: published.sum(:likes_count) }
  end

  private

  def new_avatar_is_usable
    blob = @new_avatar_blob
    errors.add(:avatar, "must be uploaded by you") unless blob.metadata["uploader_id"] == id
    errors.add(:avatar, "is already used by a note") if ActiveStorage::Attachment.where(blob: blob, record_type: "Post").exists?
  end
end
