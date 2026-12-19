require "swagger_helper"

RSpec.describe "Topics and uploads", type: :request do
  path "/api/v1/topics" do
    get "Every topic, in display order" do
      tags "Topics"
      operationId "listTopics"
      produces "application/json"

      response "200", "Topics" do
        schema "$ref" => "#/components/schemas/TopicList"

        run_test! do
          expect(response.parsed_body["data"].first["slug"]).to eq("travel")
        end
      end
    end
  end

  path "/api/v1/uploads" do
    post "Upload an image for a note" do
      tags "Uploads"
      operationId "createUpload"
      description "JPEG, PNG or WebP, up to 10 MB. Pass the returned signed_id in the note's image_ids."
      consumes "multipart/form-data"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :file, in: :formData, required: true, schema: {
        type: :object,
        properties: { file: { type: :string, format: :binary } },
        required: %w[file]
      }

      let(:Authorization) { bearer(users(:linh)) }

      response "201", "Uploaded" do
        schema "$ref" => "#/components/schemas/Upload"
        let(:file) { Rack::Test::UploadedFile.new(file_fixture("photo.png"), "image/png") }

        run_test!
      end

      response "422", "Not an accepted image" do
        schema "$ref" => "#/components/schemas/ValidationErrors"
        let(:file) { Rack::Test::UploadedFile.new(file_fixture("drawing.svg"), "image/svg+xml") }

        run_test!
      end
    end
  end
end
