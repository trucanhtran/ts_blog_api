require "test_helper"

class DemoDataTest < ActiveSupport::TestCase
  PASSWORD = "demo-password-1".freeze

  setup do
    @file = Tempfile.new([ "demo", ".yml" ])
    @file.write(<<~YAML)
      users:
        - { username: demo.one, name: Demo One, bio: First demo user }
        - { username: demo.two, name: Demo Two }
        - { username: demo.three, name: Demo Three }
        - { username: demo.four, name: Demo Four }
      posts:
        - { author: demo.one, topic: travel, title: Demo trip, content: Hello, images: [ photo.png, wide.jpg ] }
        - { author: demo.two, topic: food, title: Demo food, images: [ photo.png ] }
      comments: [ "Nice!" ]
    YAML
    @file.flush
    @images_dir = file_fixture_path.to_s
  end

  teardown { @file.close! }

  def seed!
    DemoData.seed!(file: @file.path, password: PASSWORD, images_dir: @images_dir, log: StringIO.new)
  end

  test "seed creates users, notes with images in order, likes and comments" do
    counts = seed!

    assert_equal 4, counts[:users]
    assert_equal 2, counts[:posts]
    one = User.find_by!(username: "demo.one")
    assert_equal "demo.one@example.com", one.email
    assert_equal "First demo user", one.bio
    assert one.authenticate(PASSWORD)

    trip = one.posts.find_by!(title: "Demo trip")
    assert trip.published?
    assert_equal "travel", trip.topic.slug
    assert_equal %w[photo.png wide.jpg], trip.ordered_images.map { |image| image.blob.filename.to_s }
    assert trip.ordered_images.all? { |image| image.blob.metadata["uploader_id"] == one.id }
    assert_operator trip.reload.likes_count, :>=, 3
    assert_not trip.reactions.exists?(user: one), "authors do not like their own notes"
  end

  test "seed is idempotent" do
    seed!

    assert_no_difference [ "User.count", "Post.count", "Reaction.count", "Comment.count" ] do
      counts = seed!
      assert_equal 0, counts[:users] + counts[:posts]
    end
  end

  test "seed needs a password of at least 8 characters" do
    error = assert_raises(DemoData::Error) do
      DemoData.seed!(file: @file.path, password: "short", images_dir: @images_dir, log: StringIO.new)
    end
    assert_match "DEMO_PASSWORD", error.message
  end

  test "seed refuses local images outside the images directory" do
    @file.rewind
    @file.truncate(0)
    @file.write(<<~YAML)
      users: [ { username: demo.one, name: Demo One } ]
      posts: [ { author: demo.one, topic: travel, title: Escape, images: [ ../../../config/master.key ] } ]
    YAML
    @file.flush

    error = assert_raises(DemoData::Error) { seed! }
    assert_match "outside DEMO_IMAGES_DIR", error.message
    assert_not Post.exists?(title: "Escape")
  end

  test "seed refuses non-https image URLs" do
    error = assert_raises(DemoData::Error) { DemoData.download(URI("http://example.com/a.jpg")) }
    assert_match "https", error.message
  end

  test "cleanup deletes demo accounts and their activity but keeps real users" do
    real = User.create!(username: "real.user", name: "Real", email: "real@mail.test", password: "password123")
    real_post = real.posts.create!(title: "Real note", published: true)
    seed!
    demo = User.find_by!(username: "demo.one")
    Reaction.create!(user: demo, reactionable: real_post, kind: "like")
    real_post.comments.create!(user: demo, content: "Demo comment")
    assert_equal 1, real_post.reload.likes_count

    counts = DemoData.cleanup!(log: StringIO.new)

    assert_operator counts[:users], :>=, 4
    assert_equal 0, DemoData.demo_users.count
    assert User.exists?(real.id)
    assert_equal 0, real_post.reload.likes_count
    assert_equal 0, real_post.comments_count
    assert_not Post.exists?(title: "Demo trip")
    assert_not ActiveStorage::Attachment.where(record_type: "Post").where.not(record_id: Post.select(:id)).exists?
  end
end
