module Api
  module V1
    # GET /api/v1/topics
    class TopicsController < ::Api::BaseController
      allow_unauthenticated_access only: :index

      def index
        json_response({ data: serialize(Topic.ordered, each_serializer: TopicSerializer) })
      end
    end
  end
end
