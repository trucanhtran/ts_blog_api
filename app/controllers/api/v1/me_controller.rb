module Api
  module V1
    # GET /api/v1/me
    class MeController < ::Api::BaseController
      def show
        json_response(serialize(current_user, serializer: CurrentUserSerializer))
      end
    end
  end
end
