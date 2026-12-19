require "swagger_helper"

RSpec.describe "Auth", type: :request do
  path "/api/v1/auth/sign_up" do
    post "Create an account and sign in" do
      tags "Auth"
      operationId "signUp"
      consumes "application/json"
      produces "application/json"
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/SignUpInput" }

      response "201", "Signed up" do
        schema "$ref" => "#/components/schemas/AuthResponse"
        let(:body) { { user: { username: "an.nguyen", name: "An Nguyễn", email: "an@example.com", password: "password123" } } }

        run_test! do
          expect(response.parsed_body.dig("user", "email")).to eq("an@example.com")
        end
      end

      response "422", "Invalid or taken username / email" do
        schema "$ref" => "#/components/schemas/ValidationErrors"
        let(:body) { { user: { username: users(:linh).username, name: "X", email: "x@example.com", password: "short" } } }

        run_test!
      end
    end
  end

  path "/api/v1/auth/sign_in" do
    post "Sign in with email and password" do
      tags "Auth"
      operationId "signIn"
      consumes "application/json"
      produces "application/json"
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/SignInInput" }

      response "200", "Signed in" do
        schema "$ref" => "#/components/schemas/AuthResponse"
        let(:body) { { email: users(:linh).email, password: "password123" } }

        run_test!
      end

      response "401", "Wrong email or password" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:body) { { email: users(:linh).email, password: "wrong-password" } }

        run_test!
      end
    end
  end

  path "/api/v1/auth/sign_out" do
    delete "Sign out (revokes the token)" do
      tags "Auth"
      operationId "signOut"
      security [ bearer: [] ]

      response "204", "Signed out" do
        let(:Authorization) { bearer(users(:linh)) }

        run_test!
      end

      response "401", "Missing or invalid token" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { "Bearer not-a-token" }

        run_test!
      end
    end
  end

  path "/api/v1/me" do
    get "The signed-in user" do
      tags "Auth"
      operationId "getMe"
      produces "application/json"
      security [ bearer: [] ]

      response "200", "Current user" do
        schema "$ref" => "#/components/schemas/CurrentUser"
        let(:Authorization) { bearer(users(:linh)) }

        run_test!
      end

      response "401", "Missing or invalid token" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { "Bearer not-a-token" }

        run_test!
      end
    end

    patch "Edit the signed-in user's profile" do
      tags "Users"
      operationId "updateMe"
      consumes "application/json"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :body, in: :body, required: true, schema: { "$ref" => "#/components/schemas/ProfileInput" }

      let(:Authorization) { bearer(users(:linh)) }

      response "200", "Updated" do
        schema "$ref" => "#/components/schemas/CurrentUser"
        let(:body) { { user: { name: "Linh Ân", bio: "Đi đâu cũng ghi lại.", avatar_id: Upload.id_for(upload_blob(users(:linh))) } } }

        run_test! do
          expect(response.parsed_body["avatar_url"]).to be_present
        end
      end

      response "422", "Invalid profile" do
        schema "$ref" => "#/components/schemas/ValidationErrors"
        let(:body) { { user: { username: "minh_tran" } } }

        run_test!
      end

      response "401", "Not signed in" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { nil }
        let(:body) { { user: { name: "X" } } }

        run_test!
      end
    end
  end

  path "/api/v1/me/likes" do
    get "Notes the signed-in user liked, most recently liked first" do
      tags "Users"
      operationId "listMyLikes"
      produces "application/json"
      security [ bearer: [] ]
      parameter name: :cursor, in: :query, required: false, schema: { type: :string }
      parameter name: :per_page, in: :query, required: false, schema: { type: :integer, minimum: 1, maximum: 100, default: 20 }

      response "200", "A page of notes" do
        schema "$ref" => "#/components/schemas/PostPage"
        let(:Authorization) { bearer(users(:minh)) }

        before { users(:minh).reactions.create!(reactionable: posts(:dalat), kind: "like") }

        run_test! do
          expect(response.parsed_body["data"].map { |post| post["id"] }).to eq([ posts(:dalat).id ])
        end
      end

      response "401", "Not signed in" do
        schema "$ref" => "#/components/schemas/ApiError"
        let(:Authorization) { nil }

        run_test!
      end
    end
  end
end
