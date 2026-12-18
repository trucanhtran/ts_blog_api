# Absolute URLs in API responses (image URLs) are built from APP_URL, the
# public address of this API, e.g. https://api.todaystory.app
app_url = URI(ENV.fetch("APP_URL", "http://localhost:3000"))

Rails.application.routes.default_url_options = {
  protocol: app_url.scheme,
  host: app_url.host,
  port: app_url.port
}.compact
