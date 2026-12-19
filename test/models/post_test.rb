require "test_helper"

class PostTest < ActiveSupport::TestCase
  test "requires an author and a title" do
    post = Post.new(content: "x")
    assert_not post.valid?
    assert_includes post.errors.attribute_names, :user
    assert_includes post.errors.attribute_names, :title
  end

  test "is published by default" do
    assert Post.new.published?
  end

  test "drafts are only visible to their author" do
    draft = posts(:draft)
    assert draft.visible_to?(users(:linh))
    assert_not draft.visible_to?(users(:minh))
    assert_not draft.visible_to?(nil)
  end

  test "destroying a post destroys its comments" do
    assert_difference -> { Comment.count }, -1 do
      posts(:dalat).destroy!
    end
  end
end
