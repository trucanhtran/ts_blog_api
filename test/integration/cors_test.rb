require "test_helper"

class CorsTest < ActionDispatch::IntegrationTest
  test "allows the web app origin" do
    process :options, api_v1_posts_path, headers: {
      "Origin" => "http://localhost:3001",
      "Access-Control-Request-Method" => "POST",
      "Access-Control-Request-Headers" => "authorization, content-type"
    }

    assert_equal "http://localhost:3001", response.headers["Access-Control-Allow-Origin"]
    assert_match(/POST/i, response.headers["Access-Control-Allow-Methods"])
  end

  test "does not allow unknown origins" do
    get api_v1_posts_path, headers: { "Origin" => "https://evil.example" }

    assert_nil response.headers["Access-Control-Allow-Origin"]
  end
end
