module Api
  module V1
    class PostsController < ::Api::BaseController
      include PostFeed

      FEEDS = [ nil, "", "for_you" ].freeze # "following" (with follows) and "nearby" come later

      allow_unauthenticated_access only: %i[index show]
      before_action :set_post, only: %i[show update destroy]

      # GET /api/v1/posts?topic=<slug>&q=<search>&cursor=&per_page=
      # With `q`, meta also has `total`: how many notes match.
      def index
        return json_response({ error: "Unknown feed" }, :bad_request) unless FEEDS.include?(params[:feed])

        scope = Post.published
        if params[:topic].present?
          topic = Topic.find_by(slug: params[:topic])
          scope = topic ? scope.where(topic: topic) : scope.none
        end
        searching = params[:q].to_s.strip.present?
        scope = scope.search(params[:q]) if searching

        posts, meta = cursor_paginate(feed_includes(scope))
        meta[:total] = scope.count if searching
        json_response({ data: serialize_feed(posts), meta: meta })
      end

      # GET /api/v1/posts/:id
      def show
        render_post(@post)
      end

      # POST /api/v1/posts
      def create
        post = current_user.posts.new
        save_post(post, :created)
      end

      # PATCH/PUT /api/v1/posts/:id
      def update
        return render_forbidden unless @post.editable_by?(current_user)

        save_post(@post, :ok)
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
        @post = feed_includes(Post).find(params[:id])
        raise ActiveRecord::RecordNotFound unless @post.visible_to?(current_user)
      end

      def save_post(post, status)
        attrs = post_params
        post.assign_attributes(attrs.slice(:title, :content, :published))
        post.topic = find_topic(attrs[:topic]) if attrs.key?(:topic)
        post.image_blobs = Upload.find_blobs!(attrs[:image_ids]) if attrs.key?(:image_ids)

        if post.save
          render_post(post.reload, status)
        else
          render_errors(post)
        end
      end

      def find_topic(slug)
        return if slug.blank?

        Topic.find_by(slug: slug) || raise(UnprocessableParams, "Topic is not a known topic")
      end

      def post_params
        params.require(:post).permit(:title, :content, :published, :topic, image_ids: [])
      end

      def render_post(post, status = :ok)
        json_response(serialize(post, serializer: PostDetailSerializer, scope: current_user, scope_name: :current_user), status)
      end
    end
  end
end
