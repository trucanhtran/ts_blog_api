module Api
  class BaseController < ApplicationController
    include ActionController::HttpAuthentication::Token::ControllerMethods
    include Authentication
    include CursorPagination

    # Request data that passed `permit` but cannot be used; rendered as 422.
    class UnprocessableParams < StandardError; end

    before_action :api_request_format

    # Handlers are matched from the bottom up, so the catch-all comes first.
    rescue_from StandardError, with: :handle_error
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActionController::ParameterMissing, with: :handle_bad_request
    rescue_from CursorPagination::InvalidCursor do
      json_response({ error: "Invalid cursor" }, :bad_request)
    end
    rescue_from UnprocessableParams, Upload::Invalid do |exception|
      json_response({ errors: [ exception.message ] }, :unprocessable_content)
    end

    protected

    def api_request_format
      request.format = :json
    end

    def json_response(data, status = :ok)
      render json: data, status: status
    end

    # Serialize up front and render plain JSON, so nested payloads
    # ({ token:, user: }, { data:, meta: }) and single records render the same way.
    def serialize(resource, **options)
      ActiveModelSerializers::SerializableResource.new(resource, **options).as_json
    end

    def render_errors(record)
      json_response({ errors: record.errors.full_messages }, :unprocessable_content)
    end

    def render_forbidden
      json_response({ error: "Forbidden" }, :forbidden)
    end

    def handle_error(exception)
      Rails.error.report(exception, handled: true)
      Rails.logger.error("API Error: #{exception.class} - #{exception.message}")

      # Never leak internals (SQL, file paths, secrets) outside development.
      message = Rails.env.development? ? exception.message : "Internal server error"
      json_response({ error: message }, :internal_server_error)
    end

    def handle_not_found
      json_response({ error: "Resource not found" }, :not_found)
    end

    def handle_bad_request(exception)
      json_response({ error: exception.message }, :bad_request)
    end
  end
end
