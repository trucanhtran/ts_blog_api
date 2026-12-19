module Api
  module V1
    # Public profiles and people search.
    class UsersController < ::Api::BaseController
      include PostFeed

      allow_unauthenticated_access only: %i[index show posts]
      before_action :set_user, only: %i[show posts]

      # GET /api/v1/users?q=<name or username>&cursor=&per_page=
      def index
        query = params[:q].to_s.strip
        return json_response({ error: "q is required" }, :bad_request) if query.blank?

        users, meta = cursor_paginate(User.search(query).with_attached_avatar)
        json_response({ data: serialize(users, each_serializer: UserSerializer), meta: meta })
      end

      # GET /api/v1/users/:username
      def show
        json_response(serialize(@user, serializer: ProfileSerializer))
      end

      # GET /api/v1/users/:username/posts?cursor=&per_page=
      # Published notes, newest first; the user also sees their own drafts.
      def posts
        scope = @user.posts
        scope = scope.published unless current_user == @user
        posts, meta = cursor_paginate(feed_includes(scope))
        json_response({ data: serialize_feed(posts), meta: meta })
      end

      private

      def set_user
        @user = User.find_by!(username: params[:username].to_s.downcase)
      end
    end
  end
end
