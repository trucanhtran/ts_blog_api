require "test_helper"

class Api::V1::UploadsTest < ActionDispatch::IntegrationTest
  def upload(file, content_type: "image/png", token: sign_in_as(users(:linh)))
    post api_v1_uploads_path, params: { file: fixture_file_upload(file, content_type) }, headers: auth_headers(token)
  end

  test "stores an image and returns an upload id with its size" do
    assert_difference -> { ActiveStorage::Blob.count }, 1 do
      upload("photo.png")
    end

    assert_response :created
    assert json["signed_id"].present?
    assert_equal [ 40, 60 ], [ json["width"], json["height"] ]
    assert_equal "image/png", json["content_type"]
    assert_match %r{/rails/active_storage/representations/}, json["url"]
    assert_equal users(:linh).id, ActiveStorage::Blob.last.metadata["uploader_id"]
  end

  test "detects the type from the file's bytes, not its name or declared type" do
    upload("wide.jpg", content_type: "image/png")

    assert_response :created
    assert_equal "image/jpeg", json["content_type"]
  end

  test "requires authentication" do
    post api_v1_uploads_path, params: { file: fixture_file_upload("photo.png", "image/png") }
    assert_response :unauthorized
  end

  test "rejects files that are not readable images" do
    assert_no_difference -> { ActiveStorage::Blob.count } do
      upload("fake.png")
    end
    assert_response :unprocessable_content
    assert_equal [ "The image could not be read" ], json["errors"]
  end

  test "rejects types other than JPEG, PNG and WebP" do
    upload("drawing.svg", content_type: "image/svg+xml")

    assert_response :unprocessable_content
    assert_equal [ "Only JPEG, PNG or WebP images are allowed" ], json["errors"]
  end

  test "rejects files over the size limit" do
    Rails.configuration.x.uploads.max_bytes = 100
    upload("photo.png")

    assert_response :unprocessable_content
    assert_match "too large", json["errors"].first
  ensure
    Rails.configuration.x.uploads.max_bytes = nil
  end

  test "a missing file is a bad request" do
    post api_v1_uploads_path, params: {}, headers: auth_headers(sign_in_as(users(:linh)))
    assert_response :bad_request
  end

  test "the returned URL serves a resized image" do
    upload("photo.png")

    get json["url"]
    follow_redirect! while response.redirect?

    assert_response :ok
    assert_equal "image/png", response.media_type
  end
end
