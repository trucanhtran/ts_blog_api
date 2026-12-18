require "test_helper"

class Api::V1::LikesTest < ActionDispatch::IntegrationTest
  test "like and unlike are idempotent and keep the count" do
    token = sign_in_as(users(:minh))
    note = posts(:dalat)

    2.times do
      post api_v1_post_like_path(note), headers: auth_headers(token), as: :json
      assert_response :ok
      assert_equal({ "liked" => true, "likes_count" => 1 }, json)
    end

    2.times do
      delete api_v1_post_like_path(note), headers: auth_headers(token), as: :json
      assert_response :ok
      assert_equal({ "liked" => false, "likes_count" => 0 }, json)
    end
  end

  test "the feed and the note show whether the signed-in user liked it" do
    token = sign_in_as(users(:minh))
    post api_v1_post_like_path(posts(:dalat)), headers: auth_headers(token), as: :json

    get api_v1_posts_path, headers: auth_headers(token), as: :json
    liked = json["data"].to_h { |p| [ p["id"], [ p["liked"], p["likes_count"] ] ] }
    assert_equal [ true, 1 ], liked[posts(:dalat).id]
    assert_equal [ false, 0 ], liked[posts(:hoian).id]

    get api_v1_post_path(posts(:dalat)), headers: auth_headers(token), as: :json
    assert json["liked"]

    get api_v1_post_path(posts(:dalat)), as: :json
    assert_not json["liked"]
    assert_equal 1, json["likes_count"]
  end

  test "requires authentication and a visible note" do
    post api_v1_post_like_path(posts(:dalat)), as: :json
    assert_response :unauthorized

    post api_v1_post_like_path(posts(:draft)), headers: auth_headers(sign_in_as(users(:minh))), as: :json
    assert_response :not_found
  end

  test "deleting a note removes its likes" do
    users(:minh).reactions.create!(reactionable: posts(:hoian), kind: "like")

    assert_difference -> { Reaction.count }, -1 do
      posts(:hoian).destroy!
    end
  end
end
