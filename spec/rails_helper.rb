require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

# The specs in spec/requests document the API for swagger/v1/swagger.yaml. They share
# the Minitest fixtures (test/fixtures) so both suites describe the same data.
module SpecAuthHelpers
  def token_for(user, password: "password123")
    post "/api/v1/auth/sign_in", params: { email: user.email, password: password }, as: :json
    raise "sign in failed for #{user.email}: #{response.status}" unless response.status == 200

    response.parsed_body["token"]
  end

  def bearer(user)
    "Bearer #{token_for(user)}"
  end

  def upload_blob(user, file: "photo.png", content_type: "image/png")
    ActiveStorage::Blob.create_and_upload!(
      io: file_fixture(file).open, filename: file, content_type: content_type,
      metadata: { "uploader_id" => user.id }
    ).tap(&:analyze)
  end
end

RSpec.configure do |config|
  config.fixture_paths = [ Rails.root.join("test/fixtures") ]
  config.file_fixture_path = Rails.root.join("test/fixtures/files")
  config.global_fixtures = :all
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  config.include SpecAuthHelpers, type: :request
end
