# A single note: the feed fields plus every image at detail size. The author
# also gets each image's upload_id, to keep or reorder images in PATCH /posts/:id.
class PostDetailSerializer < PostSerializer
  attribute :images

  def images
    owner = scope.present? && scope.id == object.user_id

    object.ordered_images.map do |attachment|
      json = image_json(attachment, :large)
      owner ? json.merge(upload_id: Upload.id_for(attachment.blob)) : json
    end
  end
end
