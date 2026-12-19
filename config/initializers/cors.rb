# Be sure to restart your server when you modify this file.

# Cross-Origin Resource Sharing for the web app (ts_blog_fe).
#
# CORS_ORIGINS is a comma-separated list of allowed origins, e.g.
#   CORS_ORIGINS=https://todaystory.app,https://www.todaystory.app
# Outside production it defaults to the Next.js dev server on port 3001.
# Auth uses a bearer token, not cookies, so credentials are not allowed.
# Read more: https://github.com/cyu/rack-cors

default_origins = Rails.env.production? ? "" : "http://localhost:3001,http://127.0.0.1:3001"
cors_origins = ENV.fetch("CORS_ORIGINS", default_origins).split(",").map(&:strip).reject(&:empty?)

if cors_origins.any?
  Rails.application.config.middleware.insert_before 0, Rack::Cors do
    allow do
      origins(*cors_origins)

      resource "/api/*",
        headers: :any,
        methods: %i[get post put patch delete options head],
        max_age: 600
    end
  end
end
