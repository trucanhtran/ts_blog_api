module Api
  module V1
    # POST /api/v1/auth/sign_up
    class RegistrationsController < ::Api::BaseController
      allow_unauthenticated_access only: :create
      rate_limit to: 10, within: 1.hour, only: :create,
        with: -> { json_response({ error: "Too many requests. Try again later." }, :too_many_requests) }

      def create
        user = User.new(registration_params)

        if user.save
          _session, token = start_session_for(user)
          json_response({ token: token, user: serialize(user, serializer: CurrentUserSerializer) }, :created)
        else
          render_errors(user)
        end
      end

      private

      def registration_params
        params.require(:user).permit(:username, :name, :email, :password)
      end
    end
  end
end
