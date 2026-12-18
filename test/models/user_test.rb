require "test_helper"

class UserTest < ActiveSupport::TestCase
  def build_user(**attrs)
    User.new({ username: "new_user", name: "New User", email: "new@example.com", password: "password123" }.merge(attrs))
  end

  test "normalizes email and username" do
    user = build_user(email: "  New@Example.COM ", username: " New_User ")
    assert_equal "new@example.com", user.email
    assert_equal "new_user", user.username
  end

  test "rejects duplicate username and email regardless of case" do
    assert_not build_user(username: "LINH.AN").valid?
    assert_not build_user(email: "LINH@example.com").valid?
  end

  test "validates username format and length" do
    assert_not build_user(username: "ab").valid?
    assert_not build_user(username: "has space").valid?
    assert_not build_user(username: "emoji✨").valid?
    assert build_user(username: "ok.name_1").valid?
  end

  test "requires a password of 8 to 72 characters" do
    assert_not build_user(password: nil).valid?
    assert_not build_user(password: "short").valid?
    assert_not build_user(password: "a" * 73).valid?
    assert build_user(password: "a" * 8).valid?
  end

  test "destroying a user removes their posts and sessions and keeps their comments" do
    user = users(:minh)
    Session.start_for(user)
    comment = comments(:on_dalat)

    assert_difference -> { Post.count } => -1, -> { Session.count } => -1 do
      user.destroy!
    end
    assert_nil comment.reload.user_id
  end
end
