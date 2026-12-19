require "swagger_helper"

RSpec.describe "Comments", type: :request do
  path "/api/v1/posts/{post_id}/comments" do
    parameter name: :post_id, in: :path, schema: { type: :integer }

    get "Comments on a note, oldest first" do
      tags "Comments"
      operationId "listComments"
      produces "application/json"
      parameter name: :cursor, in: :query, required: false, schema: { type: :string }
      parameter name: :per_page, in: :query, required: false, schema: { type: :integer, minimum: 1, maximum: 100, default: 20 }

      response "200", "A page of comments" do
        schema "$ref" => "#/components/schemas/CommentPage"
        let(:post_id) { posts(:dalat).id }

        run_test! do
          expect(response.parsed_body["data"].size).to eq(1)
        end
      end

      response "404", "Missing note" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:post_id) { posts(:draft).id }

        run_test!
      end
    end

    post "Comment on a note" do
      tags "Comments"
      operationId "createComment"
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/CommentInput" }

      let(:post_id) { posts(:hoian).id }
      let(:Authorization) { bearer(users(:linh)) }

      response "201", "Created" do
        schema "$ref" => "#/components/schemas/Comment"
        let(:body) { { comment: { content: "Mùa mưa vẫn đẹp!" } } }

        run_test!
      end

      response "422", "Empty comment" do
        schema "$ref" => "#/components/schemas/ValidationErrors"
        let(:body) { { comment: { content: "" } } }

        run_test!
      end
    end
  end

  path "/api/v1/comments/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }

    get "A comment" do
      tags "Comments"
      operationId "getComment"
      produces "application/json"

      response "200", "The comment" do
        schema "$ref" => "#/components/schemas/Comment"
        let(:id) { comments(:on_dalat).id }

        run_test!
      end
    end

    patch "Edit a comment (author only)" do
      tags "Comments"
      operationId "updateComment"
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/CommentInput" }

      let(:id) { comments(:on_dalat).id }
      let(:body) { { comment: { content: "Lưu lại để đi tháng 12!" } } }

      response "200", "Updated" do
        schema "$ref" => "#/components/schemas/Comment"
        let(:Authorization) { bearer(users(:minh)) }

        run_test!
      end

      response "403", "Not the author" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { bearer(users(:linh)) }

        run_test!
      end
    end

    delete "Delete a comment (its author, the note's author or an admin)" do
      tags "Comments"
      operationId "deleteComment"
      security [ bearer: [] ]

      let(:id) { comments(:on_dalat).id }

      response "204", "Deleted" do
        let(:Authorization) { bearer(users(:minh)) }

        run_test!
      end
    end
  end
end
