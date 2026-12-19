require "rails_helper"

# Builds swagger/v1/swagger.yaml from the specs in spec/requests:
#   bin/rails rswag:specs:swaggerize
# Every operation has an operationId, which becomes the method name in the generated
# clients (see Makefile and openapitools.json).
RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s

  # Paths and responses are written in the order the examples run, so a random
  # order would reshuffle swagger.yaml on every run (and fail the CI drift check).
  config.order = :defined

  nullable_string = { type: :string, nullable: true }
  timestamp = { type: :string, format: "date-time" }

  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "TS (Today Story) API",
        version: "v1",
        description: <<~TEXT
          JSON API behind the Today Story web app.

          **Auth**: `POST /auth/sign_up` or `POST /auth/sign_in` returns a `token`. Send it as
          `Authorization: Bearer <token>`. Endpoints marked with a lock need it; the feed,
          note detail, comments and topics are public.

          **Pagination**: lists return `{ data, meta: { next_cursor, per_page } }`. Pass
          `meta.next_cursor` back as `cursor` for the next page; it is `null` on the last one.

          **Errors**: `{ "error": "..." }`, or `{ "errors": ["..."] }` for validation failures (422).
        TEXT
      },
      servers: [
        { url: "http://localhost:3000", description: "Local (docker compose)" }
      ],
      components: {
        securitySchemes: {
          bearer: { type: :http, scheme: :bearer, description: "Token from sign_in / sign_up" }
        },
        schemas: {
          ApiError: {
            type: :object,
            properties: { error: { type: :string } },
            required: %w[error]
          },
          ValidationErrors: {
            type: :object,
            properties: { errors: { type: :array, items: { type: :string } } },
            required: %w[errors]
          },
          PageMeta: {
            type: :object,
            properties: {
              next_cursor: nullable_string.merge(description: "Opaque; null on the last page"),
              per_page: { type: :integer },
              total: { type: :integer, description: "Only on search results (GET /posts?q=): how many notes match" }
            },
            required: %w[next_cursor per_page]
          },
          Author: {
            type: :object,
            description: "Public profile",
            properties: {
              id: { type: :integer },
              username: { type: :string },
              name: { type: :string },
              bio: nullable_string,
              avatar_url: nullable_string,
              created_at: timestamp
            },
            required: %w[id username name bio avatar_url created_at]
          },
          CurrentUser: {
            description: "The signed-in user, with private fields",
            allOf: [
              { "$ref" => "#/components/schemas/Author" },
              { type: :object, properties: { email: { type: :string, format: :email } }, required: %w[email] }
            ]
          },
          Profile: {
            description: "A public profile with the counts shown in its header",
            allOf: [
              { "$ref" => "#/components/schemas/Author" },
              {
                type: :object,
                properties: {
                  posts_count: { type: :integer, description: "Published notes" },
                  likes_count: { type: :integer, description: "Likes received on published notes" }
                },
                required: %w[posts_count likes_count]
              }
            ]
          },
          AuthorPage: {
            type: :object,
            properties: {
              data: { type: :array, items: { "$ref" => "#/components/schemas/Author" } },
              meta: { "$ref" => "#/components/schemas/PageMeta" }
            },
            required: %w[data meta]
          },
          ProfileInput: {
            type: :object,
            properties: {
              user: {
                type: :object,
                description: "Send only what changes",
                properties: {
                  name: { type: :string, example: "Linh An" },
                  username: { type: :string, example: "linh.an", description: "3-30 chars: a-z, 0-9, _ and ." },
                  bio: { type: :string, nullable: true, maxLength: 300 },
                  avatar_id: {
                    type: :string, nullable: true,
                    description: "Upload id (signed_id) from POST /uploads; null removes the avatar"
                  }
                }
              }
            },
            required: %w[user]
          },
          AuthResponse: {
            type: :object,
            properties: {
              token: { type: :string },
              user: { "$ref" => "#/components/schemas/CurrentUser" }
            },
            required: %w[token user]
          },
          SignUpInput: {
            type: :object,
            properties: {
              user: {
                type: :object,
                properties: {
                  username: { type: :string, example: "linh.an", description: "3-30 chars: a-z, 0-9, _ and ." },
                  name: { type: :string, example: "Linh An" },
                  email: { type: :string, format: :email, example: "linh@example.com" },
                  password: { type: :string, format: :password, minLength: 8, example: "password123" }
                },
                required: %w[username name email password]
              }
            },
            required: %w[user]
          },
          SignInInput: {
            type: :object,
            properties: {
              email: { type: :string, format: :email, example: "linh@example.com" },
              password: { type: :string, format: :password, example: "password123" }
            },
            required: %w[email password]
          },
          Topic: {
            type: :object,
            properties: { slug: { type: :string, example: "travel" }, name: { type: :string, example: "Du lịch" } },
            required: %w[slug name]
          },
          TopicList: {
            type: :object,
            properties: { data: { type: :array, items: { "$ref" => "#/components/schemas/Topic" } } },
            required: %w[data]
          },
          Image: {
            type: :object,
            description: "width/height are the original's; the variant at url keeps its ratio",
            properties: {
              url: { type: :string },
              width: { type: :integer, nullable: true },
              height: { type: :integer, nullable: true }
            },
            required: %w[url width height]
          },
          NoteImage: {
            allOf: [
              { "$ref" => "#/components/schemas/Image" },
              {
                type: :object,
                properties: {
                  upload_id: { type: :string, description: "Only for the note's author: pass back in image_ids to keep the image" }
                }
              }
            ]
          },
          Post: {
            type: :object,
            description: "A note, as it appears in feeds",
            properties: {
              id: { type: :integer },
              title: { type: :string },
              content: { type: :string, nullable: true },
              summary: { type: :string, nullable: true },
              word_count: { type: :integer },
              published: { type: :boolean },
              topic: { allOf: [ { "$ref" => "#/components/schemas/Topic" } ], nullable: true },
              cover: { allOf: [ { "$ref" => "#/components/schemas/Image" } ], nullable: true },
              likes_count: { type: :integer },
              liked: { type: :boolean },
              saved: { type: :boolean, description: "Always false until collections ship" },
              comments_count: { type: :integer },
              created_at: timestamp,
              updated_at: timestamp,
              author: { allOf: [ { "$ref" => "#/components/schemas/Author" } ], nullable: true }
            },
            required: %w[id title content summary word_count published topic cover likes_count liked saved
              comments_count created_at updated_at author]
          },
          PostDetail: {
            allOf: [
              { "$ref" => "#/components/schemas/Post" },
              {
                type: :object,
                properties: { images: { type: :array, items: { "$ref" => "#/components/schemas/NoteImage" } } },
                required: %w[images]
              }
            ]
          },
          PostPage: {
            type: :object,
            properties: {
              data: { type: :array, items: { "$ref" => "#/components/schemas/Post" } },
              meta: { "$ref" => "#/components/schemas/PageMeta" }
            },
            required: %w[data meta]
          },
          PostInput: {
            type: :object,
            properties: {
              post: {
                type: :object,
                properties: {
                  title: { type: :string, example: "3 ngày ở Đà Lạt" },
                  content: { type: :string, example: "Lịch trình chi tiết…" },
                  published: { type: :boolean, description: "false saves a draft only the author can see" },
                  topic: { type: :string, nullable: true, example: "travel", description: "Topic slug" },
                  image_ids: {
                    type: :array, items: { type: :string },
                    description: "signed_id values from POST /uploads; the first is the cover. Replaces the set on update."
                  }
                }
              }
            },
            required: %w[post]
          },
          LikeState: {
            type: :object,
            properties: { liked: { type: :boolean }, likes_count: { type: :integer } },
            required: %w[liked likes_count]
          },
          Comment: {
            type: :object,
            properties: {
              id: { type: :integer },
              content: { type: :string },
              post_id: { type: :integer },
              created_at: timestamp,
              updated_at: timestamp,
              author: { allOf: [ { "$ref" => "#/components/schemas/Author" } ], nullable: true, description: "null once the author deleted their account" }
            },
            required: %w[id content post_id created_at updated_at author]
          },
          CommentPage: {
            type: :object,
            properties: {
              data: { type: :array, items: { "$ref" => "#/components/schemas/Comment" } },
              meta: { "$ref" => "#/components/schemas/PageMeta" }
            },
            required: %w[data meta]
          },
          CommentInput: {
            type: :object,
            properties: {
              comment: {
                type: :object,
                properties: { content: { type: :string, example: "Hay quá!" } },
                required: %w[content]
              }
            },
            required: %w[comment]
          },
          Upload: {
            type: :object,
            properties: {
              signed_id: { type: :string, description: "Pass in post image_ids" },
              url: { type: :string, description: "Card-size preview" },
              width: { type: :integer },
              height: { type: :integer },
              content_type: { type: :string },
              byte_size: { type: :integer }
            },
            required: %w[signed_id url width height content_type byte_size]
          }
        }
      }
    }
  }

  # Responses are validated against these schemas (and their `required` keys), so
  # the docs fail the specs when they drift from the API.
  config.openapi_format = :yaml
end
