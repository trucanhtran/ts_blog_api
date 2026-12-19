module Api
  module V1
    class CommentsController < ::Api::BaseController
      allow_unauthenticated_access only: %i[index show]
      before_action :set_post, only: %i[index create]
      before_action :set_comment, only: %i[show update destroy]

      # GET /api/v1/posts/:post_id/comments (oldest first)
      def index
        comments, meta = cursor_paginate(@post.comments.includes(user: { avatar_attachment: :blob }), direction: :asc)

        json_response({ data: serialize(comments, each_serializer: CommentSerializer), meta: meta })
      end

      # GET /api/v1/comments/:id
      def show
        json_response(serialize(@comment, serializer: CommentSerializer))
      end

      # POST /api/v1/posts/:post_id/comments
      def create
        comment = @post.comments.new(comment_params.merge(user: current_user))

        if comment.save
          json_response(serialize(comment, serializer: CommentSerializer), :created)
        else
          render_errors(comment)
        end
      end

      # PATCH/PUT /api/v1/comments/:id
      def update
        return render_forbidden unless @comment.editable_by?(current_user)

        if @comment.update(comment_params)
          json_response(serialize(@comment, serializer: CommentSerializer))
        else
          render_errors(@comment)
        end
      end

      # DELETE /api/v1/comments/:id
      def destroy
        return render_forbidden unless @comment.removable_by?(current_user)

        @comment.destroy!
        head :no_content
      end

      private

      def set_post
        @post = Post.find(params[:post_id])
        raise ActiveRecord::RecordNotFound unless @post.visible_to?(current_user)
      end

      def set_comment
        @comment = Comment.includes(:post, :user).find(params[:id])
        raise ActiveRecord::RecordNotFound unless @comment.post.visible_to?(current_user)
      end

      def comment_params
        params.require(:comment).permit(:content)
      end
    end
  end
end
