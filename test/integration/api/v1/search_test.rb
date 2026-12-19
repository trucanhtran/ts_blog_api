require "test_helper"

class Api::V1::SearchTest < ActionDispatch::IntegrationTest
  test "notes match title or content, ignoring case and accents, with a total" do
    get api_v1_posts_path, params: { q: "DA LAT" }
    assert_response :ok
    assert_equal [ posts(:dalat).id ], json["data"].map { |p| p["id"] }
    assert_equal 1, json["meta"]["total"]

    get api_v1_posts_path, params: { q: "thang 10" }
    assert_equal [ posts(:hoian).id ], json["data"].map { |p| p["id"] }
  end

  test "every word must match, in any order, and drafts never match" do
    get api_v1_posts_path, params: { q: "lat ngay" }
    assert_equal [ posts(:dalat).id ], json["data"].map { |p| p["id"] }

    get api_v1_posts_path, params: { q: "lat hoi" }
    assert_empty json["data"]

    get api_v1_posts_path, params: { q: "nháp" }
    assert_empty json["data"]
    assert_equal 0, json["meta"]["total"]
  end

  test "search combines with the topic filter" do
    get api_v1_posts_path, params: { q: "a", topic: "travel" }
    assert_equal [ posts(:dalat).id ], json["data"].map { |p| p["id"] }
  end

  test "LIKE wildcards are matched literally" do
    get api_v1_posts_path, params: { q: "%" }
    assert_empty json["data"]
  end

  test "the feed has no total without a query" do
    get api_v1_posts_path
    assert_not json["meta"].key?("total")
  end

  test "people match name or username, ignoring accents" do
    get api_v1_users_path, params: { q: "tran" }
    assert_response :ok
    assert_equal [ "minh_tran" ], json["data"].map { |u| u["username"] }
    assert_not json["data"].first.key?("email")

    get api_v1_users_path, params: { q: "linh.an" }
    assert_equal [ "linh.an" ], json["data"].map { |u| u["username"] }
  end

  test "people search needs a query" do
    get api_v1_users_path, params: { q: " " }
    assert_response :bad_request
  end
end
