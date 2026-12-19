# An image a user uploads before attaching it to a note (POST /api/v1/uploads).
#
# The client gets an upload id: a signed blob id with its own purpose, so the
# blob ids that appear in public image URLs cannot be used to attach someone
# else's image. Each blob also records who uploaded it.
module Upload
  ALLOWED_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_PIXELS = 40_000_000 # larger images are refused before any processing
  PURPOSE = :upload
  ID_TTL = 1.day

  class Invalid < StandardError; end

  module_function

  def max_bytes
    Rails.configuration.x.uploads.max_bytes || 10.megabytes
  end

  # Stores an uploaded image for `user`. Returns the analysed blob or raises Invalid.
  def create!(file, user:)
    raise Invalid, "File is missing" unless file.respond_to?(:tempfile) && file.respond_to?(:original_filename)
    raise Invalid, "File is too large (max #{max_bytes / 1.megabyte} MB)" if file.size > max_bytes

    content_type = Marcel::MimeType.for(file.tempfile, name: file.original_filename)
    raise Invalid, "Only JPEG, PNG or WebP images are allowed" unless ALLOWED_TYPES.include?(content_type)

    blob = ActiveStorage::Blob.create_and_upload!(
      io: file.tempfile,
      filename: file.original_filename,
      content_type: content_type,
      identify: false,
      metadata: { "uploader_id" => user.id }
    )
    check_dimensions!(blob)
    blob
  end

  def id_for(blob)
    blob.signed_id(purpose: PURPOSE, expires_in: ID_TTL)
  end

  # Blobs for these upload ids, in order. Raises Invalid if any id is unknown or expired.
  def find_blobs!(ids)
    Array(ids).map do |id|
      ActiveStorage::Blob.find_signed(id.to_s, purpose: PURPOSE) || raise(Invalid, "Images are invalid or have expired; upload them again")
    end
  end

  def check_dimensions!(blob)
    blob.analyze
    width, height = blob.metadata.values_at("width", "height")

    if width.blank? || height.blank?
      blob.purge
      raise Invalid, "The image could not be read"
    elsif width * height > MAX_PIXELS
      blob.purge
      raise Invalid, "The image is too large (max #{MAX_PIXELS / 1_000_000} megapixels)"
    end
  end
  private_class_method :check_dimensions!
end
