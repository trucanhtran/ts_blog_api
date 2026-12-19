require "test_helper"

class Api::V1::TopicsTest < ActionDispatch::IntegrationTest
  test "lists topics in order" do
    get api_v1_topics_path, as: :json

    assert_response :ok
    assert_equal [ { "slug" => "travel", "name" => "Du lịch" }, { "slug" => "food", "name" => "Ẩm thực" } ], json["data"]
  end

  test "filters the feed by topic" do
    get api_v1_posts_path, params: { topic: "travel" }
    assert_equal [ posts(:dalat).id ], json["data"].map { |p| p["id"] }
    assert_equal "travel", json["data"].first.dig("topic", "slug")

    get api_v1_posts_path, params: { topic: "unknown" }
    assert_response :ok
    assert_empty json["data"]
  end

  test "feeds other than the default are not available yet" do
    get api_v1_posts_path, params: { feed: "following" }
    assert_response :bad_request
  end

  test "seed_defaults! creates the web app's topics idempotently" do
    2.times { Topic.seed_defaults! }

    assert_equal Topic::DEFAULTS.map(&:first), Topic.ordered.pluck(:slug)
  end
end
