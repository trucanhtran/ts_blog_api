# GET /users/:username: the public profile plus counts for the profile header.
class ProfileSerializer < UserSerializer
  attributes :posts_count, :likes_count

  def posts_count
    stats[:posts_count]
  end

  # Likes received on the user's published notes.
  def likes_count
    stats[:likes_count]
  end

  private

  def stats
    @stats ||= object.profile_stats
  end
end
