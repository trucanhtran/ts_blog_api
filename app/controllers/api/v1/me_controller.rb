module Api
  module V1
    # The signed-in user's own account.
    class MeController < ::Api::BaseController
      include PostFeed

      # GET /api/v1/me
      def show
        render_me
      end

      # PATCH /api/v1/me { user: { name, username, bio, avatar_id } }
      # Send only what changes. `avatar_id` is an upload id from POST /uploads,
      # or null to remove the avatar.
      def update
        attrs = me_params
        current_user.assign_attributes(attrs.slice(:name, :username, :bio))
        current_user.avatar_blob = attrs[:avatar_id].presence && Upload.find_blobs!([ attrs[:avatar_id] ]).first if attrs.key?(:avatar_id)

        if current_user.save
          render_me
        else
          render_errors(current_user)
        end
      end

      # GET /api/v1/me/likes?cursor=&per_page=
      # Notes the user liked, most recently liked first. The cursor follows the likes.
      def likes
        likes = current_user.reactions.where(kind: "like", reactionable_type: "Post")
          .joins("INNER JOIN posts ON posts.id = reactions.reactionable_id")
          .merge(Post.where(published: true).or(Post.where(user_id: current_user.id)))
        likes, meta = cursor_paginate(likes)

        posts_by_id = feed_includes(Post.where(id: likes.map(&:reactionable_id))).index_by(&:id)
        posts = likes.filter_map { |like| posts_by_id[like.reactionable_id] }
        json_response({ data: serialize_feed(posts), meta: meta })
      end

      private

      def me_params
        params.require(:user).permit(:name, :username, :bio, :avatar_id)
      end

      def render_me
        json_response(serialize(current_user.reload, serializer: CurrentUserSerializer))
      end
    end
  end
end
