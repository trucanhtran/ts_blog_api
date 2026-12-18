module Api
  module V1
    class PostsController < ::Api::BaseController
      allow_unauthenticated_access only: %i[index show]
      before_action :set_post, only: %i[show update destroy]

      # GET /api/v1/posts
      def index
        posts, meta = cursor_paginate(Post.published.includes(:user))

        json_response({ data: serialize(posts, each_serializer: PostSerializer), meta: meta })
      end

      # GET /api/v1/posts/:id
      def show
        json_response(serialize(@post, serializer: PostSerializer))
      end

      # POST /api/v1/posts
      def create
        post = current_user.posts.new(post_params)

        if post.save
          json_response(serialize(post, serializer: PostSerializer), :created)
        else
          render_errors(post)
        end
      end

      # PATCH/PUT /api/v1/posts/:id
      def update
        return render_forbidden unless @post.editable_by?(current_user)

        if @post.update(post_params)
          json_response(serialize(@post, serializer: PostSerializer))
        else
          render_errors(@post)
        end
      end

      # DELETE /api/v1/posts/:id
      def destroy
        return render_forbidden unless @post.removable_by?(current_user)

        @post.destroy!
        head :no_content
      end

      private

      # Drafts are only visible to their author; everyone else gets a 404.
      def set_post
        @post = Post.includes(:user).find(params[:id])
        raise ActiveRecord::RecordNotFound unless @post.visible_to?(current_user)
      end

      def post_params
        params.require(:post).permit(:title, :content, :published)
      end
    end
  end
end
