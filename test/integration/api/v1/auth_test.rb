require "test_helper"

class Api::V1::AuthTest < ActionDispatch::IntegrationTest
  test "sign up creates a user and returns a token" do
    assert_difference -> { User.count } => 1, -> { Session.count } => 1 do
      post api_v1_sign_up_path, params: {
        user: { username: "Hoa.Nguyen", name: "Hoa Nguyen", email: "Hoa@Example.com", password: "password123" }
      }, as: :json
    end

    assert_response :created
    assert json["token"].present?
    assert_equal "hoa.nguyen", json.dig("user", "username")
    assert_equal "hoa@example.com", json.dig("user", "email")
    assert_not json["user"].key?("password_digest")
  end

  test "sign up with invalid data returns errors" do
    post api_v1_sign_up_path, params: {
      user: { username: "linh.an", name: "", email: "bad", password: "short" }
    }, as: :json

    assert_response :unprocessable_content
    assert json["errors"].any? { |e| e.include?("Username has already been taken") }
    assert json["errors"].any? { |e| e.include?("Password is too short") }
  end

  test "sign up cannot make itself an admin" do
    post api_v1_sign_up_path, params: {
      user: { username: "sneaky", name: "S", email: "s@example.com", password: "password123", admin: true }
    }, as: :json

    assert_response :created
    assert_not User.find_by(username: "sneaky").admin?
  end

  test "sign in returns a token for valid credentials" do
    post api_v1_sign_in_path, params: { email: "LINH@example.com", password: "password123" }, as: :json

    assert_response :ok
    assert json["token"].present?
    assert_equal users(:linh).id, json.dig("user", "id")
  end

  test "sign in rejects a wrong password or unknown email with the same message" do
    post api_v1_sign_in_path, params: { email: "linh@example.com", password: "wrong-password" }, as: :json
    assert_response :unauthorized
    wrong_password = json["error"]

    post api_v1_sign_in_path, params: { email: "nobody@example.com", password: "password123" }, as: :json
    assert_response :unauthorized
    assert_equal wrong_password, json["error"]
  end

  test "me requires a valid token" do
    get api_v1_me_path, as: :json
    assert_response :unauthorized
    assert_match "Bearer", response.headers["WWW-Authenticate"]

    get api_v1_me_path, headers: auth_headers("garbage"), as: :json
    assert_response :unauthorized
  end

  test "me returns the signed-in user" do
    token = sign_in_as(users(:linh))

    get api_v1_me_path, headers: auth_headers(token), as: :json

    assert_response :ok
    assert_equal "linh.an", json["username"]
    assert_equal "linh@example.com", json["email"]
  end

  test "sign out revokes only the current token" do
    phone = sign_in_as(users(:linh))
    laptop = sign_in_as(users(:linh))

    delete api_v1_sign_out_path, headers: auth_headers(phone), as: :json
    assert_response :no_content

    get api_v1_me_path, headers: auth_headers(phone), as: :json
    assert_response :unauthorized

    get api_v1_me_path, headers: auth_headers(laptop), as: :json
    assert_response :ok
  end
end
