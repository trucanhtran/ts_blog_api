ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all
  end
end

module AuthHelpers
  def sign_in_as(user, password: "password123")
    post api_v1_sign_in_path, params: { email: user.email, password: password }, as: :json
    assert_response :ok
    response.parsed_body["token"]
  end

  def auth_headers(token)
    { "Authorization" => "Bearer #{token}" }
  end

  def json
    response.parsed_body
  end
end

module ActionDispatch
  class IntegrationTest
    include AuthHelpers
  end
end
