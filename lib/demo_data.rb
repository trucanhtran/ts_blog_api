require "net/http"

# Demo accounts and notes for the live site, loaded from a YAML file (see db/demo/demo.yml).
# Run through `bin/rails demo:seed` / `demo:cleanup`, locally or from the "Production task"
# workflow. It talks to the database and storage directly, so the API's rate limits do not apply,
# while models and Upload still validate everything.
#
# Demo accounts are recognised by their email domain: example.com is reserved (RFC 2606), so no
# real user can sign up with it.
module DemoData
  EMAIL_DOMAIN = "example.com".freeze
  MAX_REDIRECTS = 3

  class Error < StandardError; end

  module_function

  def demo_users
    User.where("users.email LIKE ?", "%@#{EMAIL_DOMAIN}")
  end

  # Creates the users, notes, likes and comments in `file` that do not exist yet. Images are
  # file names under `images_dir` or https URLs. Returns counts of what was created.
  def seed!(file:, password:, images_dir: nil, log: $stdout)
    raise Error, "Set DEMO_PASSWORD (at least 8 characters)" if password.to_s.length < 8

    data = YAML.safe_load_file(file)
    Topic.seed_defaults!
    counts = Hash.new(0)
    users = data.fetch("users").to_h { |attrs| [ attrs.fetch("username"), find_or_create_user(attrs, password, counts) ] }

    new_posts = data.fetch("posts").filter_map do |attrs|
      author = users.fetch(attrs.fetch("author")) { raise Error, "Unknown author #{attrs["author"]}" }
      next if author.posts.exists?(title: attrs.fetch("title"))

      post = create_post(author, attrs, images_dir)
      counts[:posts] += 1
      log.puts "post #{post.id} by #{author.username}: #{post.title}"
      post
    end

    add_reactions(new_posts, users.values, data.fetch("comments", []), counts)
    counts
  end

  # Deletes every demo account with its notes, images, likes and comments.
  def cleanup!(log: $stdout)
    counts = Hash.new(0)
    demo_users.find_each do |user|
      Reaction.where(user: user).find_each { |reaction| reaction.destroy! && counts[:likes] += 1 }
      Comment.where(user: user).find_each { |comment| comment.destroy! && counts[:comments] += 1 }
      user.posts.find_each do |post|
        post.images.purge
        post.destroy!
        counts[:posts] += 1
      end
      user.avatar.purge
      user.destroy!
      counts[:users] += 1
      log.puts "deleted #{user.username}"
    end
    counts
  end

  def find_or_create_user(attrs, password, counts)
    User.find_by(username: attrs.fetch("username")) || User.create!(
      username: attrs.fetch("username"),
      name: attrs.fetch("name"),
      bio: attrs["bio"],
      email: "#{attrs.fetch("username")}@#{EMAIL_DOMAIN}",
      password: password
    ).tap { counts[:users] += 1 }
  end

  def create_post(author, attrs, images_dir)
    post = author.posts.new(
      title: attrs.fetch("title"),
      content: attrs["content"],
      published: true,
      topic: Topic.find_by!(slug: attrs.fetch("topic"))
    )
    post.image_blobs = Array(attrs["images"]).map { |source| upload(source, author, images_dir) }
    post.save!
    post
  end

  def upload(source, user, images_dir)
    io, filename = open_image(source, images_dir)
    file = ActionDispatch::Http::UploadedFile.new(tempfile: io, filename: filename)
    Upload.create!(file, user: user)
  ensure
    io&.close
  end

  def open_image(source, images_dir)
    if source.start_with?("https://")
      [ download(URI(source)), File.basename(URI(source).path).presence || "image.jpg" ]
    else
      raise Error, "Set DEMO_IMAGES_DIR to use local image #{source}" if images_dir.blank?

      path = File.expand_path(source, images_dir)
      raise Error, "Image #{source} is outside DEMO_IMAGES_DIR" unless path.start_with?(File.expand_path(images_dir) + "/")

      [ File.open(path, "rb"), File.basename(path) ]
    end
  end

  def download(uri, redirects_left = MAX_REDIRECTS)
    raise Error, "Only https image URLs are allowed" unless uri.scheme == "https"

    response = Net::HTTP.get_response(uri)
    case response
    when Net::HTTPRedirection
      raise Error, "Too many redirects for #{uri}" if redirects_left.zero?

      download(URI.join(uri, response["location"]), redirects_left - 1)
    when Net::HTTPSuccess
      raise Error, "Image too large: #{uri}" if response.body.bytesize > Upload.max_bytes

      Tempfile.new([ "demo", ".jpg" ], binmode: true).tap do |file|
        file.write(response.body)
        file.rewind
      end
    else
      raise Error, "Could not download #{uri}: HTTP #{response.code}"
    end
  end

  # Each new note gets likes and up to 3 comments from other demo users. Seeded, so the same
  # file gives the same result.
  def add_reactions(posts, users, comments, counts)
    random = Random.new(42)
    posts.each do |post|
      others = users.reject { |user| user.id == post.user_id }
      others.sample([ random.rand(3..12), others.size ].min, random: random).each do |user|
        Reaction.find_or_create_by!(user: user, reactionable: post, kind: "like")
        counts[:likes] += 1
      end
      next if comments.empty?

      others.sample(random.rand(0..3), random: random).each do |user|
        post.comments.create!(user: user, content: comments.sample(random: random))
        counts[:comments] += 1
      end
    end
  end
end
