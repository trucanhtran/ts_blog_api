require "test_helper"

class CommentTest < ActiveSupport::TestCase
  test "nobody signed out can remove a comment, even on a note without an author" do
    legacy_post = Post.new(title: "legacy")
    legacy_post.save!(validate: false)
    comment = legacy_post.comments.create!(user: users(:minh), content: "hi")

    assert_not comment.removable_by?(nil)
    assert comment.removable_by?(users(:minh))
    assert comment.removable_by?(users(:admin))
    assert_not comment.removable_by?(users(:linh))
  end
end
