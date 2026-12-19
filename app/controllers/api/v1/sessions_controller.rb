module Api
  module V1
    class SessionsController < ::Api::BaseController
      allow_unauthenticated_access only: :create
      rate_limit to: 10, within: 3.minutes, only: :create,
        with: -> { json_response({ error: "Too many requests. Try again later." }, :too_many_requests) }

      # POST /api/v1/auth/sign_in
      def create
        # authenticate_by runs in constant time whether or not the email exists.
        user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

        if user
          _session, token = start_session_for(user)
          json_response({ token: token, user: serialize(user, serializer: CurrentUserSerializer) })
        else
          json_response({ error: "Invalid email or password" }, :unauthorized)
        end
      end

      # DELETE /api/v1/auth/sign_out — ends only the current device's session.
      def destroy
        Current.session.destroy!
        Current.reset
        head :no_content
      end
    end
  end
end
