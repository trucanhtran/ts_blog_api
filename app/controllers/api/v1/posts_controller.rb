module Api
  module V1
    class PostsController < ::Api::BaseController
      FEEDS = [ nil, "", "for_you" ].freeze # "following" and "nearby" arrive in Sprints 2 and 3

      allow_unauthenticated_access only: %i[index show]
      before_action :set_post, only: %i[show update destroy]

      # GET /api/v1/posts?topic=<slug>&cursor=&per_page=
      def index
        return json_response({ error: "Unknown feed" }, :bad_request) unless FEEDS.include?(params[:feed])

        scope = Post.published.includes(:user, :topic, images_attachments: :blob)
        if params[:topic].present?
          topic = Topic.find_by(slug: params[:topic])
          scope = topic ? scope.where(topic: topic) : scope.none
        end

        posts, meta = cursor_paginate(scope)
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
        @post = Post.includes(:user, :topic, images_attachments: :blob).find(params[:id])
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

      def serialize_feed(posts)
        liked_ids = if current_user
          current_user.reactions.where(kind: "like", reactionable_type: "Post", reactionable_id: posts.map(&:id))
            .pluck(:reactionable_id).to_set
        else
          Set.new
        end

        serialize(posts, each_serializer: PostSerializer, scope: current_user, scope_name: :current_user, liked_ids: liked_ids)
      end
    end
  end
end
