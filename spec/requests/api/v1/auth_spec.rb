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
  end
end
