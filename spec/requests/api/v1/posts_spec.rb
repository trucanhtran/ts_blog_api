require "swagger_helper"

RSpec.describe "Posts", type: :request do
  path "/api/v1/posts" do
    get "Feed of published notes, newest first" do
      tags "Posts"
      operationId "listPosts"
      produces "application/json"
      security [ {}, { bearer: [] } ]
      parameter name: :topic, in: :query, required: false, schema: { type: :string }, description: "Topic slug"
      parameter name: :q, in: :query, required: false, schema: { type: :string },
        description: "Search title and content, ignoring case and accents; every word must match. Adds meta.total"
      parameter name: :feed, in: :query, required: false, schema: { type: :string, enum: %w[for_you] },
        description: "Only for_you for now (following and nearby come later)"
      parameter name: :cursor, in: :query, required: false, schema: { type: :string }
      parameter name: :per_page, in: :query, required: false, schema: { type: :integer, minimum: 1, maximum: 100, default: 20 }

      response "200", "A page of notes (liked is true for the viewer's likes when signed in)" do
        schema "$ref" => "#/components/schemas/PostPage"
        let(:topic) { "travel" }

        run_test! do
          expect(response.parsed_body["data"].map { |post| post["id"] }).to eq([ posts(:dalat).id ])
        end
      end

      response "200", "Search results", document: false do
        schema "$ref" => "#/components/schemas/PostPage"
        let(:q) { "da lat" }

        run_test! do
          expect(response.parsed_body["meta"]["total"]).to eq(1)
        end
      end

      response "400", "Unknown feed or invalid cursor" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:feed) { "nearby" }

        run_test!
      end
    end

    post "Publish a note or save a draft" do
      tags "Posts"
      operationId "createPost"
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/PostInput" }

      let(:Authorization) { bearer(users(:linh)) }

      response "201", "Created" do
        schema "$ref" => "#/components/schemas/PostDetail"
        let(:body) do
          image = upload_blob(users(:linh))
          { post: { title: "Phở Hà Nội", content: "Năm quán ngon.", topic: "food", image_ids: [ Upload.id_for(image) ] } }
        end

        run_test! do
          expect(response.parsed_body["images"].size).to eq(1)
        end
      end

      response "422", "Invalid note" do
        schema "$ref" => "#/components/schemas/ValidationErrors"
        let(:body) { { post: { title: "", content: "x" } } }

        run_test!
      end

      response "401", "Not signed in" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { nil }
        let(:body) { { post: { title: "x" } } }

        run_test!
      end
    end
  end

  path "/api/v1/posts/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }

    get "A note with all its images" do
      tags "Posts"
      operationId "getPost"
      produces "application/json"
      security [ {}, { bearer: [] } ]

      response "200", "The note" do
        schema "$ref" => "#/components/schemas/PostDetail"
        let(:id) { posts(:dalat).id }

        run_test!
      end

      response "404", "Missing, or a draft of someone else" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:id) { posts(:draft).id }

        run_test!
      end
    end

    patch "Edit a note (author only)" do
      tags "Posts"
      operationId "updatePost"
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/PostInput" }

      let(:body) { { post: { title: "3 ngày 2 đêm ở Đà Lạt" } } }
      let(:id) { posts(:dalat).id }

      response "200", "Updated" do
        schema "$ref" => "#/components/schemas/PostDetail"
        let(:Authorization) { bearer(users(:linh)) }

        run_test!
      end

      response "403", "Not the author" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { bearer(users(:minh)) }

        run_test!
      end
    end

    delete "Delete a note (author or admin)" do
      tags "Posts"
      operationId "deletePost"
      security [ bearer: [] ]

      let(:id) { posts(:dalat).id }

      response "204", "Deleted" do
        let(:Authorization) { bearer(users(:linh)) }

        run_test!
      end

      response "403", "Not allowed" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { bearer(users(:minh)) }

        run_test!
      end
    end
  end

  path "/api/v1/posts/{post_id}/like" do
    parameter name: :post_id, in: :path, schema: { type: :integer }

    post "Like a note (idempotent)" do
      tags "Likes"
      operationId "likePost"
      produces "application/json"
      security [ bearer: [] ]

      response "200", "Like state after the change" do
        schema "$ref" => "#/components/schemas/LikeState"
        let(:Authorization) { bearer(users(:minh)) }
        let(:post_id) { posts(:dalat).id }

        run_test! do
          expect(response.parsed_body).to eq("liked" => true, "likes_count" => 1)
        end
      end

      response "404", "Missing note" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { bearer(users(:minh)) }
        let(:post_id) { 0 }

        run_test!
      end
    end

    delete "Unlike a note (idempotent)" do
      tags "Likes"
      operationId "unlikePost"
      produces "application/json"
      security [ bearer: [] ]

      response "200", "Like state after the change" do
        schema "$ref" => "#/components/schemas/LikeState"
        let(:Authorization) { bearer(users(:minh)) }
        let(:post_id) { posts(:dalat).id }

        run_test! do
          expect(response.parsed_body).to eq("liked" => false, "likes_count" => 0)
        end
      end
    end
  end
end
