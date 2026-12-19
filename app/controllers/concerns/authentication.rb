# Bearer-token authentication for the JSON API.
#
#   Authorization: Bearer <token>
#
# Every action requires a signed-in user unless the controller opts out with
# `allow_unauthenticated_access`. Public actions still pick up the user when a
# valid token is sent, so responses can be personalised.
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :resume_session
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  def authenticated?
    Current.session.present?
  end

  def current_user
    Current.user
  end

  def resume_session
    Current.session ||= authenticate_with_http_token { |token, _options| Session.find_active_by_token(token) }
  end

  def require_authentication
    return if authenticated?

    request_http_token_authentication_header
    render json: { error: "Unauthorized" }, status: :unauthorized
  end

  def request_http_token_authentication_header
    headers["WWW-Authenticate"] = %(Bearer realm="Application")
  end

  def start_session_for(user)
    Session.start_for(user, ip_address: request.remote_ip, user_agent: request.user_agent)
  end
end
