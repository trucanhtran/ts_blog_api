require "test_helper"

class Api::V1::PostsTest < ActionDispatch::IntegrationTest
  test "index lists published posts newest first with authors" do
    get api_v1_posts_path, as: :json

    assert_response :ok
    titles = json["data"].map { |p| p["title"] }
    assert_equal [ posts(:hoian), posts(:dalat) ].sort_by(&:id).reverse.map(&:title), titles
    assert_not_includes titles, posts(:draft).title
    assert_equal "linh.an", json["data"].find { |p| p["id"] == posts(:dalat).id }.dig("author", "username")
    assert_nil json["meta"]["next_cursor"]
  end

  test "index pages with an opaque cursor" do
    user = users(:linh)
    5.times { |i| user.posts.create!(title: "Note #{i}") }
    seen = []
    cursor = nil

    loop do
      get api_v1_posts_path, params: { per_page: "3", cursor: cursor }.compact
      assert_response :ok
      assert_operator json["data"].size, :<=, 3
      seen.concat(json["data"].map { |p| p["id"] })
      cursor = json["meta"]["next_cursor"]
      break if cursor.nil?
    end

    assert_equal Post.published.order(id: :desc).ids, seen
  end

  test "index clamps per_page and ignores junk values" do
    get api_v1_posts_path, params: { per_page: "1000" }
    assert_equal 100, json["meta"]["per_page"]

    get api_v1_posts_path, params: { per_page: "abc" }
    assert_response :ok
    assert_equal 20, json["meta"]["per_page"]

    get api_v1_posts_path, params: { per_page: "-5" }
    assert_equal 1, json["meta"]["per_page"]
  end

  test "index rejects a malformed cursor" do
    get api_v1_posts_path, params: { cursor: "not-base64!" }
    assert_response :bad_request

    get api_v1_posts_path, params: { cursor: Base64.urlsafe_encode64({ id: "1 OR 1=1" }.to_json) }
    assert_response :bad_request
  end

  test "show hides drafts from everyone but the author" do
    get api_v1_post_path(posts(:draft)), as: :json
    assert_response :not_found

    get api_v1_post_path(posts(:draft)), headers: auth_headers(sign_in_as(users(:minh))), as: :json
    assert_response :not_found

    get api_v1_post_path(posts(:draft)), headers: auth_headers(sign_in_as(users(:linh))), as: :json
    assert_response :ok
  end

  test "create requires authentication" do
    assert_no_difference -> { Post.count } do
      post api_v1_posts_path, params: { post: { title: "Hi" } }, as: :json
    end
    assert_response :unauthorized
  end

  test "create assigns the signed-in user as author" do
    token = sign_in_as(users(:minh))

    post api_v1_posts_path, params: { post: { title: "Phở Hà Nội", content: "Ngon", user_id: users(:linh).id } },
      headers: auth_headers(token), as: :json

    assert_response :created
    assert_equal users(:minh).id, Post.find(json["id"]).user_id
    assert json["published"]
  end

  test "create with missing params returns 400 and invalid params 422" do
    token = sign_in_as(users(:minh))

    # Rails wraps known attributes sent at the top level, so only a body with
    # none of them is missing the post.
    post api_v1_posts_path, params: { unrelated: "x" }, headers: auth_headers(token), as: :json
    assert_response :bad_request

    post api_v1_posts_path, params: { post: { title: "" } }, headers: auth_headers(token), as: :json
    assert_response :unprocessable_content
    assert_includes json["errors"], "Title can't be blank"
  end

  test "only the author can update" do
    patch api_v1_post_path(posts(:dalat)), params: { post: { title: "Hacked" } },
      headers: auth_headers(sign_in_as(users(:minh))), as: :json
    assert_response :forbidden

    patch api_v1_post_path(posts(:dalat)), params: { post: { title: "Đà Lạt 4 ngày" } },
      headers: auth_headers(sign_in_as(users(:linh))), as: :json
    assert_response :ok
    assert_equal "Đà Lạt 4 ngày", posts(:dalat).reload.title
  end

  test "the author or an admin can delete, including posts with comments" do
    delete api_v1_post_path(posts(:dalat)), headers: auth_headers(sign_in_as(users(:minh))), as: :json
    assert_response :forbidden

    delete api_v1_post_path(posts(:dalat)), headers: auth_headers(sign_in_as(users(:admin))), as: :json
    assert_response :no_content
    assert_not Post.exists?(posts(:dalat).id)

    delete api_v1_post_path(posts(:hoian)), headers: auth_headers(sign_in_as(users(:minh))), as: :json
    assert_response :no_content
  end

  test "unknown post returns 404 json" do
    get api_v1_post_path(id: 0), as: :json
    assert_response :not_found
    assert_equal "Resource not found", json["error"]
  end
end
