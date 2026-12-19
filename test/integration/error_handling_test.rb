require "test_helper"

class ErrorHandlingTest < ActionDispatch::IntegrationTest
  class BoomController < Api::BaseController
    allow_unauthenticated_access

    def show
      raise "connection to db-secret.internal:5432 failed"
    end
  end

  test "unexpected errors return a generic message" do
    with_routing do |set|
      set.draw { get "/boom", to: "error_handling_test/boom#show" }

      get "/boom"

      assert_response :internal_server_error
      assert_equal({ "error" => "Internal server error" }, response.parsed_body)
    end
  end
end
