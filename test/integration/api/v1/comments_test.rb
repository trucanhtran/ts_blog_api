require "test_helper"

class Api::V1::CommentsTest < ActionDispatch::IntegrationTest
  test "index lists a post's comments oldest first" do
    users(:linh).comments.create!(post: posts(:dalat), content: "Cảm ơn bạn!")

    get api_v1_post_comments_path(posts(:dalat)), as: :json

    assert_response :ok
    assert_equal [ "Lưu lại để đi tháng sau!", "Cảm ơn bạn!" ], json["data"].map { |c| c["content"] }
    assert_equal "minh_tran", json["data"].first.dig("author", "username")
  end

  test "comments on drafts are hidden from other users" do
    get api_v1_post_comments_path(posts(:draft)), as: :json
    assert_response :not_found
  end

  test "create adds a comment as the signed-in user and bumps the counter" do
    token = sign_in_as(users(:linh))

    assert_difference -> { posts(:hoian).reload.comments_count }, 1 do
      post api_v1_post_comments_path(posts(:hoian)), params: { comment: { content: "Mang áo mưa nhé" } },
        headers: auth_headers(token), as: :json
    end

    assert_response :created
    assert_equal users(:linh).id, json.dig("author", "id")
    assert_equal posts(:hoian).id, json["post_id"]
  end

  test "create requires authentication and content" do
    post api_v1_post_comments_path(posts(:hoian)), params: { comment: { content: "hi" } }, as: :json
    assert_response :unauthorized

    post api_v1_post_comments_path(posts(:hoian)), params: { comment: { content: " " } },
      headers: auth_headers(sign_in_as(users(:linh))), as: :json
    assert_response :unprocessable_content
  end

  test "only the comment author can edit it" do
    comment = comments(:on_dalat)

    patch api_v1_comment_path(comment), params: { comment: { content: "edited" } },
      headers: auth_headers(sign_in_as(users(:linh))), as: :json
    assert_response :forbidden

    patch api_v1_comment_path(comment), params: { comment: { content: "edited" } },
      headers: auth_headers(sign_in_as(users(:minh))), as: :json
    assert_response :ok
    assert_equal "edited", comment.reload.content
  end

  test "the post author can remove comments on their post" do
    assert_difference -> { posts(:dalat).reload.comments_count }, -1 do
      delete api_v1_comment_path(comments(:on_dalat)), headers: auth_headers(sign_in_as(users(:linh))), as: :json
    end
    assert_response :no_content
  end
end
