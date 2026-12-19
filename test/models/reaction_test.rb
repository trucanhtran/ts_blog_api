require "test_helper"

class ReactionTest < ActiveSupport::TestCase
  test "accepts known kinds only" do
    assert Reaction.new(kind: "like", user: users(:linh), reactionable: posts(:dalat)).valid?
    assert_not Reaction.new(kind: "angry", user: users(:linh), reactionable: posts(:dalat)).valid?
  end
end
