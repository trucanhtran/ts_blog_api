# TS (Today Story) — API

JSON API for TS, a social network for sharing personal experiences (notes with
photos, tips and reviews). The web app lives in
[ts_blog_fe](https://github.com/trucanhtran/ts_blog_fe).

Technologies

- Ruby: 4.0.10 (see `.ruby-version`; CI and the Dockerfile use the same version)
- Rails: ~> 8.1 (API only)
- PostgreSQL: 17
- Redis: 7
- libvips (image analysis and resizing; installed in the Dockerfile)

Endpoints, request/response shapes and conventions are documented in
[API_SETUP_EXAMPLE.md](API_SETUP_EXAMPLE.md) (endpoint reference) and
[API_GUIDE.md](API_GUIDE.md) (how the code is organised).

## Quick start (Docker Compose)

Build and start:

```bash
docker compose up --build
```

Prepare the database and load topics and demo data (demo users
`linh@example.com` and `minh@example.com`, password `password123`; demo notes
get generated placeholder images):

```bash
docker compose run --rm web bin/rails db:prepare db:seed
```

The API listens on http://localhost:3000. The web app runs on port 3001.

Stop and remove volumes:

```bash
docker compose down -v
```

## Configuration

| Variable | Default | Purpose |
| --- | --- | --- |
| `CORS_ORIGINS` | `http://localhost:3001,http://127.0.0.1:3001` outside production, empty in production | Comma-separated origins allowed to call `/api/*` from a browser |
| `DATABASE_HOST`, `DATABASE_USER`, `DATABASE_PASSWORD`, `DATABASE_NAME` | see `config/database.yml` | Development database |
| `TEST_DATABASE_NAME` | `app_test` | Test database (kept separate so tests never touch development data) |
| `DATABASE_URL` | — | Overrides `config/database.yml` (used in CI) |
| `REDIS_URL` | `redis://localhost:6379/<db>` | Redis connection |
| `APP_URL` | `http://localhost:3000` | Public address of this API, used in image URLs. Set it in production |

## Tests and checks

Run everything CI runs (style, security, tests):

```bash
docker compose run --rm web bin/ci
```

Or one at a time:

```bash
docker compose run --rm web bin/rails test
```

```bash
docker compose run --rm web bin/rubocop
```

```bash
docker compose run --rm web bin/brakeman
```

```bash
docker compose run --rm web bin/bundler-audit check --update
```

## API docs (OpenAPI)

Swagger UI: http://localhost:3000/api-docs (development only). The spec,
`swagger/v1/swagger.yaml`, is generated from the request specs in `spec/requests` (rswag),
which call the API and check each response against its schema:

```bash
docker compose run --rm -e RAILS_ENV=test web bundle exec rspec
```

```bash
docker compose run --rm -e RAILS_ENV=test web bin/rails rswag:specs:swaggerize
```

Regenerate and commit `swagger.yaml` after changing an endpoint; CI fails when it is out of
date. Client libraries (TypeScript for the web app, and others) are generated from it with
`make openapi-generate-typescript`: see [QUICKSTART.md](QUICKSTART.md) and
[OPENAPI_SETUP.md](OPENAPI_SETUP.md).

## Main folders

- `app/controllers/api/` — `BaseController` (errors, auth, pagination) and `v1/` endpoints
- `app/controllers/concerns/` — `Authentication` (bearer tokens) and `CursorPagination`
- `app/models/` — `User`, `Session`, `Post`, `Comment`, `Reaction`, `Topic`, `Upload`, `Current`
- `app/serializers/` — JSON shapes
- `config/initializers/cors.rb` — CORS
- `db/` — migrations, schema, seeds
- `test/` — model and request tests (Minitest)
- `spec/` — request specs that document the API (rswag); `swagger/v1/swagger.yaml` is their output

## Images

Images are stored with Active Storage on the local disk (`storage/`, a Kamal
volume in production). Before real users upload, move production to object
storage (S3 or Cloudflare R2) in `config/storage.yml`, and add a job that
purges uploads never attached to a note.
