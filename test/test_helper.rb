ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # An analysed image blob uploaded by `user`, as POST /uploads would store it.
    def upload_blob(user, file: "photo.png", content_type: "image/png")
      ActiveStorage::Blob.create_and_upload!(
        io: file_fixture(file).open, filename: file, content_type: content_type,
        metadata: { "uploader_id" => user.id }
      ).tap(&:analyze)
    end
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
