class Post < ApplicationRecord
  MAX_IMAGES = 9
  # Feed card (masonry column) and note detail sizes. Uploads reuse CARD_VARIANT
  # so the preview and the feed share one processed file.
  CARD_VARIANT = { resize_to_limit: [ 600, 1600 ] }.freeze
  LARGE_VARIANT = { resize_to_limit: [ 1440, 1440 ] }.freeze

  belongs_to :user
  belongs_to :topic, optional: true
  has_many :comments, dependent: :destroy
  has_many :reactions, as: :reactionable, dependent: :delete_all
  has_many_attached :images do |attachable|
    attachable.variant :card, **CARD_VARIANT
    attachable.variant :large, **LARGE_VARIANT
  end

  scope :published, -> { where(published: true) }

  # Matches title or content, ignoring case and accents ("da lat" finds "Đà Lạt").
  scope :search, ->(query) {
    Search.terms(query).reduce(all) do |scope, term|
      scope.where("unaccent(posts.title) ILIKE unaccent(:q) OR unaccent(coalesce(posts.content, '')) ILIKE unaccent(:q)", q: "%#{term}%")
    end
  }

  validates :title, presence: true, length: { maximum: 100 }
  validates :content, length: { maximum: 10_000 }
  validate :new_images_are_usable, if: -> { @new_image_blobs }

  after_save :apply_new_images, if: -> { @new_image_blobs }
  after_commit :purge_replaced_images

  # Replace the note's images with these blobs, in this order (the first is the
  # cover). Applied on save, after validation.
  def image_blobs=(blobs)
    @new_image_blobs = blobs
  end

  # Attachments in the order they were given; the first is the cover.
  def ordered_images
    images_attachments.sort_by(&:id)
  end

  def visible_to?(user)
    published? || (user.present? && user_id == user.id)
  end

  def editable_by?(user)
    user.present? && user_id == user.id
  end

  def removable_by?(user)
    editable_by?(user) || user&.admin?
  end

  def liked_by?(user)
    user.present? && reactions.exists?(user: user, kind: "like")
  end

  private

  def new_images_are_usable
    blobs = @new_image_blobs
    errors.add(:images, "must be at most #{MAX_IMAGES}") if blobs.size > MAX_IMAGES
    errors.add(:images, "must not repeat") if blobs.uniq.size != blobs.size
    errors.add(:images, "must be uploaded by you") unless blobs.all? { |blob| blob.metadata["uploader_id"] == user_id }

    attached_elsewhere = ActiveStorage::Attachment.where(blob: blobs)
      .where.not(record_type: self.class.name, record_id: id).exists?
    errors.add(:images, "are already used by another note") if attached_elsewhere
  end

  # Attachments are recreated so their ids follow the new order. Blobs that are
  # no longer used are purged once the transaction commits.
  def apply_new_images
    previous = images_attachments.includes(:blob).map(&:blob)
    ActiveStorage::Attachment.where(record: self, name: "images").delete_all
    @new_image_blobs.each { |blob| ActiveStorage::Attachment.create!(record: self, name: "images", blob: blob) }
    images_attachments.reset

    @replaced_blobs = previous - @new_image_blobs
    @new_image_blobs = nil
  end

  def purge_replaced_images
    @replaced_blobs&.each(&:purge_later)
    @replaced_blobs = nil
  end
end
