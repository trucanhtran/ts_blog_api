module Api
  module V1
    # POST /api/v1/uploads (multipart/form-data, field "file")
    #
    # Upload images first, then attach them to a note with
    # POST /api/v1/posts { post: { image_ids: [upload_id, ...] } }.
    class UploadsController < ::Api::BaseController
      rate_limit to: 120, within: 1.hour, only: :create,
        with: -> { json_response({ error: "Too many uploads. Try again later." }, :too_many_requests) }

      def create
        blob = Upload.create!(params.require(:file), user: current_user)

        json_response({
          signed_id: Upload.id_for(blob),
          url: rails_representation_url(blob.variant(Post::CARD_VARIANT)),
          width: blob.metadata["width"],
          height: blob.metadata["height"],
          content_type: blob.content_type,
          byte_size: blob.byte_size
        }, :created)
      end
    end
  end
end
