require "test_helper"

class Api::V1::ProfilesTest < ActionDispatch::IntegrationTest
  test "a profile shows public fields and counts, never the email" do
    users(:minh).reactions.create!(reactionable: posts(:dalat), kind: "like")

    get api_v1_user_path("Linh.An"), as: :json

    assert_response :ok
    assert_equal "linh.an", json["username"]
    assert_equal 1, json["posts_count"], "drafts are not counted"
    assert_equal 1, json["likes_count"]
    assert_nil json["avatar_url"]
    assert_not json.key?("email")
  end

  test "an unknown username is 404" do
    get api_v1_user_path("nobody"), as: :json
    assert_response :not_found
  end

  test "a user's notes are published only, except to the user" do
    get posts_api_v1_user_path("linh.an"), as: :json
    assert_response :ok
    assert_equal [ posts(:dalat).id ], json["data"].map { |p| p["id"] }

    get posts_api_v1_user_path("linh.an"), headers: auth_headers(sign_in_as(users(:linh))), as: :json
    assert_equal [ posts(:draft).id, posts(:dalat).id ].sort, json["data"].map { |p| p["id"] }.sort
  end

  test "PATCH /me updates the profile and sets and removes the avatar" do
    user = users(:linh)
    token = sign_in_as(user)
    upload_id = Upload.id_for(upload_blob(user))

    patch api_v1_me_path, params: { user: { name: "Linh Ân", bio: "Đi đâu cũng ghi lại.", avatar_id: upload_id } },
      headers: auth_headers(token), as: :json

    assert_response :ok
    assert_equal "Linh Ân", json["name"]
    assert_equal "Đi đâu cũng ghi lại.", json["bio"]
    assert_match %r{/rails/active_storage/representations/}, json["avatar_url"]
    assert_equal "linh@example.com", json["email"]

    get api_v1_user_path("linh.an"), as: :json
    assert_equal json["avatar_url"], response.parsed_body["avatar_url"]

    patch api_v1_me_path, params: { user: { avatar_id: nil } }, headers: auth_headers(token), as: :json
    assert_response :ok
    assert_nil json["avatar_url"]
    assert_not user.reload.avatar.attached?
  end

  test "PATCH /me validates and refuses someone else's upload" do
    token = sign_in_as(users(:linh))

    patch api_v1_me_path, params: { user: { username: "minh_tran", name: "" } }, headers: auth_headers(token), as: :json
    assert_response :unprocessable_content
    assert_includes json["errors"], "Username has already been taken"
    assert_includes json["errors"], "Name can't be blank"

    others = Upload.id_for(upload_blob(users(:minh)))
    patch api_v1_me_path, params: { user: { avatar_id: others } }, headers: auth_headers(token), as: :json
    assert_response :unprocessable_content
    assert_includes json["errors"], "Avatar must be uploaded by you"
    assert_not users(:linh).reload.avatar.attached?

    patch api_v1_me_path, params: { user: { avatar_id: "forged" } }, headers: auth_headers(token), as: :json
    assert_response :unprocessable_content
  end

  test "PATCH /me needs a token" do
    patch api_v1_me_path, params: { user: { name: "X" } }, as: :json
    assert_response :unauthorized
  end

  test "GET /me/likes lists liked notes, most recently liked first, without others' drafts" do
    minh = users(:minh)
    minh.reactions.create!(reactionable: posts(:dalat), kind: "like")
    minh.reactions.create!(reactionable: posts(:hoian), kind: "like")
    minh.reactions.create!(reactionable: posts(:draft), kind: "like")
    token = sign_in_as(minh)

    get api_v1_me_likes_path, params: { per_page: 1 }, headers: auth_headers(token)
    assert_response :ok
    assert_equal [ posts(:hoian).id ], json["data"].map { |p| p["id"] }
    assert json["data"].first["liked"]

    get api_v1_me_likes_path, params: { per_page: 1, cursor: json["meta"]["next_cursor"] }, headers: auth_headers(token)
    assert_equal [ posts(:dalat).id ], json["data"].map { |p| p["id"] }
    assert_nil json["meta"]["next_cursor"]
  end
end
