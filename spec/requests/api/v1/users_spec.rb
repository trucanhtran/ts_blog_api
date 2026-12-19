require "swagger_helper"

RSpec.describe "Users", type: :request do
  path "/api/v1/users" do
    get "Search people by name or username" do
      tags "Users"
      operationId "searchUsers"
      produces "application/json"
      parameter name: :q, in: :query, required: true, schema: { type: :string },
        description: "Ignores case and accents; every word must match"
      parameter name: :cursor, in: :query, required: false, schema: { type: :string }
      parameter name: :per_page, in: :query, required: false, schema: { type: :integer, minimum: 1, maximum: 100, default: 20 }

      response "200", "A page of people" do
        schema "$ref" => "#/components/schemas/AuthorPage"
        let(:q) { "tran" }

        run_test! do
          expect(response.parsed_body["data"].map { |user| user["username"] }).to eq([ "minh_tran" ])
        end
      end

      response "400", "Missing query" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:q) { " " }

        run_test!
      end
    end
  end

  path "/api/v1/users/{username}" do
    parameter name: :username, in: :path, schema: { type: :string }

    get "A public profile" do
      tags "Users"
      operationId "getUser"
      produces "application/json"

      response "200", "Profile" do
        schema "$ref" => "#/components/schemas/Profile"
        let(:username) { "linh.an" }

        run_test! do
          expect(response.parsed_body["posts_count"]).to eq(1)
        end
      end

      response "404", "Unknown username" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:username) { "nobody" }

        run_test!
      end
    end
  end

  path "/api/v1/users/{username}/posts" do
    parameter name: :username, in: :path, schema: { type: :string }

    get "A user's notes, newest first (their own drafts too, for the user)" do
      tags "Users"
      operationId "listUserPosts"
      produces "application/json"
      security [ {}, { bearer: [] } ]
      parameter name: :cursor, in: :query, required: false, schema: { type: :string }
      parameter name: :per_page, in: :query, required: false, schema: { type: :integer, minimum: 1, maximum: 100, default: 20 }

      response "200", "A page of notes" do
        schema "$ref" => "#/components/schemas/PostPage"
        let(:username) { "linh.an" }

        run_test! do
          expect(response.parsed_body["data"].map { |post| post["id"] }).to eq([ posts(:dalat).id ])
        end
      end

      response "404", "Unknown username" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:username) { "nobody" }

        run_test!
      end
    end
  end
end
