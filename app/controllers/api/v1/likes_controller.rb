module Api
  module V1
    # POST /api/v1/posts/:post_id/like and DELETE /api/v1/posts/:post_id/like.
    # Both are idempotent and return the note's new like state.
    class LikesController < ::Api::BaseController
      before_action :set_post

      def create
        @post.reactions.create_or_find_by!(user: current_user, kind: "like")
        render_like_state
      end

      def destroy
        @post.reactions.where(user: current_user, kind: "like").destroy_all
        render_like_state
      end

      private

      def set_post
        @post = Post.find(params[:post_id])
        raise ActiveRecord::RecordNotFound unless @post.visible_to?(current_user)
      end

      def render_like_state
        @post.reload
        json_response({ liked: @post.liked_by?(current_user), likes_count: @post.likes_count })
      end
    end
  end
end
