require "test_helper"

class Api::V1::PostImagesTest < ActionDispatch::IntegrationTest
  setup do
    @linh = users(:linh)
    @token = sign_in_as(@linh)
  end

  def create_post(**attrs)
    post api_v1_posts_path, params: { post: { title: "Ảnh Đà Lạt" }.merge(attrs) }, headers: auth_headers(@token), as: :json
  end

  test "creates a note with images in the given order; the first is the cover" do
    tall = upload_blob(@linh)
    wide = upload_blob(@linh, file: "wide.jpg", content_type: "image/jpeg")

    create_post(image_ids: [ Upload.id_for(wide), Upload.id_for(tall) ])

    assert_response :created
    assert_equal [ 90, 60 ], json["cover"].values_at("width", "height")
    assert_equal [ [ 90, 60 ], [ 40, 60 ] ], json["images"].map { |i| i.values_at("width", "height") }
    assert json["images"].all? { |i| i["upload_id"].present? }, "the author gets upload ids back"

    get api_v1_post_path(json["id"]), as: :json
    assert json["images"].none? { |i| i.key?("upload_id") }, "other viewers do not"
    assert_equal [ [ 90, 60 ], [ 40, 60 ] ], json["images"].map { |i| i.values_at("width", "height") }
  end

  test "the feed returns each note's cover" do
    create_post(image_ids: [ Upload.id_for(upload_blob(@linh)) ])
    id = json["id"]

    get api_v1_posts_path, as: :json

    note = json["data"].find { |p| p["id"] == id }
    assert_equal [ 40, 60 ], note["cover"].values_at("width", "height")
    assert_not note.key?("images")
    assert_nil json["data"].find { |p| p["id"] == posts(:hoian).id }["cover"]
  end

  test "update replaces and reorders images and purges the ones removed" do
    a, b, c = 3.times.map { upload_blob(@linh) }
    create_post(image_ids: [ a, b, c ].map { |blob| Upload.id_for(blob) })
    id = json["id"]

    assert_enqueued_with(job: ActiveStorage::PurgeJob, args: [ b ]) do
      patch api_v1_post_path(id), params: { post: { image_ids: [ c, a ].map { |blob| Upload.id_for(blob) } } },
        headers: auth_headers(@token), as: :json
    end

    assert_response :ok
    assert_equal [ c, a ], Post.find(id).ordered_images.map(&:blob)
  end

  test "update without image_ids keeps the images" do
    create_post(image_ids: [ Upload.id_for(upload_blob(@linh)) ])
    id = json["id"]

    patch api_v1_post_path(id), params: { post: { title: "Đổi tên" } }, headers: auth_headers(@token), as: :json

    assert_response :ok
    assert_equal 1, Post.find(id).images.count
  end

  test "rejects more than nine images" do
    ids = 10.times.map { Upload.id_for(upload_blob(@linh)) }

    assert_no_difference -> { Post.count } do
      create_post(image_ids: ids)
    end
    assert_response :unprocessable_content
    assert_includes json["errors"], "Images must be at most 9"
  end

  test "rejects unknown or expired upload ids" do
    create_post(image_ids: [ "nope" ])
    assert_response :unprocessable_content

    expired = Upload.id_for(upload_blob(@linh))
    travel Upload::ID_TTL + 1.minute do
      create_post(image_ids: [ expired ])
    end
    assert_response :unprocessable_content
  end

  test "blob ids from public image URLs cannot be used as upload ids" do
    create_post(image_ids: [ upload_blob(@linh).signed_id ])

    assert_response :unprocessable_content
  end

  test "rejects someone else's upload and images already used by another note" do
    create_post(image_ids: [ Upload.id_for(upload_blob(users(:minh))) ])
    assert_response :unprocessable_content
    assert_includes json["errors"], "Images must be uploaded by you"

    blob = upload_blob(@linh)
    create_post(image_ids: [ Upload.id_for(blob) ])
    assert_response :created

    create_post(image_ids: [ Upload.id_for(blob) ])
    assert_response :unprocessable_content
    assert_includes json["errors"], "Images are already used by another note"
  end

  test "assigns a topic by slug and rejects unknown topics" do
    create_post(topic: "food")
    assert_response :created
    assert_equal({ "slug" => "food", "name" => "Ẩm thực" }, json["topic"])

    create_post(topic: "astrology")
    assert_response :unprocessable_content
    assert_equal [ "Topic is not a known topic" ], json["errors"]
  end
end
