# AGENTS.md: ts_blog_api

Guidance for AI coding assistants (Claude Code, Codex, Cursor, Copilot…) and new contributors.
Read this file first. It is short on purpose; the linked docs hold the details.

## 1. The project

**Today Story (TS)** is a photo-first social app: people post short notes with up to 9 photos,
browse them in a masonry feed, like, comment and search (accent-insensitive: "da lat" finds
"Đà Lạt"). The UI is in Vietnamese.

| Part | Repository | Production |
|---|---|---|
| JSON API (this repo) | `trucanhtran/ts_blog_api` | https://ts-blog-api.onrender.com/api/v1 (Render, Docker, Singapore) |
| Web app | `trucanhtran/ts_blog_fe` | https://ts-blog-fe.vercel.app (Vercel) |
| Database | – | Neon PostgreSQL 18 (`unaccent`) |
| Images | – | Supabase Storage through the S3 API (Active Storage) |

More context, in Confluence (space SD): "Today Story — System architecture", "Product
overview" and "Deployment & operations runbook". Tasks live in Jira project **TS**.

## 2. Stack

Ruby 4.0.10 · Rails 8.1 (API only) · Puma · PostgreSQL · Active Storage + libvips ·
active_model_serializers · rswag (OpenAPI) · Minitest (models, requests) and RSpec (rswag specs
only) · RuboCop (rails-omakase) · Brakeman · bundler-audit. Redis is optional in production.

## 3. Commands

Everything runs in Docker; the web app expects the API on port 3000.

```bash
docker compose up --build                                   # API on http://localhost:3000
docker compose run --rm web bin/rails db:prepare db:seed    # schema, topics, demo data
docker compose run --rm web bin/ci                          # everything CI runs: run before every PR
docker compose run --rm web bin/rails test                  # Minitest
docker compose run --rm web bin/rubocop -a                  # style (autocorrect safe cops)
docker compose run --rm -e RAILS_ENV=test web bundle exec rspec                           # rswag specs
docker compose run --rm -e RAILS_ENV=test web bin/rails rswag:specs:swaggerize            # regenerate swagger.yaml
```

`bin/ci` (see `config/ci.rb`) = RuboCop, bundler-audit, Brakeman, Rails tests, rswag specs and a
check that `swagger/v1/swagger.yaml` is committed up to date. GitHub Actions runs the same steps
and, on `master` only, deploys to Render through a Deploy Hook.

## 4. Code map

| Path | What lives there |
|---|---|
| `app/controllers/api/base_controller.rb` | Base for every API controller: one error format, `json_response`, `serialize`, `render_errors` (422), `render_forbidden` (403) |
| `app/controllers/api/v1/` | Endpoints: auth (registrations, sessions), me, users, posts, likes, comments, uploads, topics |
| `app/controllers/concerns/` | `Authentication` (bearer token → `Current.user`), `CursorPagination`, `PostFeed` |
| `app/models/` | `User`, `Session`, `Post`, `Comment`, `Reaction`, `Topic`, plus plain modules `Upload`, `Search`, `Current` |
| `app/serializers/` | Every JSON shape. Nothing is rendered without a serializer |
| `spec/requests/` → `swagger/v1/swagger.yaml` | rswag specs that document the API; the TypeScript client is generated from the YAML |
| `test/` | Minitest: `models/`, `integration/api/v1/`, fixtures |
| `bin/render-start`, `render.yaml`, `DEPLOY.md` | Production start (`db:prepare` then Puma), Render Blueprint, free-tier setup |
| `lib/demo_data.rb`, `lib/tasks/demo.rake`, `db/demo/` | `demo:seed` / `demo:cleanup` for demo accounts (`@example.com`); run in production through the manual "Production task" workflow (`DEPLOY.md` §7) |

`API_GUIDE.md` explains the patterns with examples; `API_SETUP_EXAMPLE.md` lists every endpoint.

## 5. Conventions

**API shape**
- Everything lives under `/api/v1`. Lists return `{ data: [...], meta: { next_cursor, per_page } }`
  using `cursor_paginate`; never offset/page pagination.
- Errors: `{ error: "..." }` for 4xx/5xx, `{ errors: [...] }` for 422 validation errors.
- Request bodies are wrapped by resource: `{ post: { ... } }`, `{ comment: { ... } }`, `{ user: { ... } }`.
- A new or changed endpoint ships with: a request test (`test/integration/api/v1/`), an rswag
  spec (`spec/requests/api/v1/`), a regenerated and committed `swagger.yaml`, and a note in the
  PR that the web app must regenerate its client.

**Rails**
- Controllers stay thin: find records, check permission, call the model, render through a
  serializer. Business rules and permission checks (`editable_by?`, `removable_by?`,
  `visible_to?`) belong in models.
- Shared controller behaviour goes in a concern; shared model behaviour in a module or concern.
  Do not add a `services/` layer for one-off logic.
- Every list query preloads what the serializer touches (`feed_includes`) to avoid N+1 queries.
- Counter columns (`likes_count`, `comments_count`) are maintained by callbacks/counter caches;
  update them only through those paths.
- Migrations: additive first (add, backfill, then remove in a later release); they run
  automatically on deploy and a rollback does not undo them. Add indexes and DB constraints
  (null, unique, foreign keys) that match the validations.
- Style is RuboCop rails-omakase: double quotes, spaces inside array brackets (`[ 1, 2 ]`).
  Do not disable cops inline without a comment explaining why.

**Naming and language**
- Code, comments, commit messages, PRs and Jira issues are in English. User-facing strings live
  in the web app (Vietnamese); the API returns English error messages.
- Comments explain *why* (constraints, security reasons), not what the next line does.

## 6. Security rules (must follow)

- **Authentication by default.** `Authentication` requires a signed-in user for every action;
  open an action only with `allow_unauthenticated_access only: ...`, and only for reads.
- **Authorization in every write.** Update/destroy check ownership through the model's
  `*_by?(current_user)` method and return `render_forbidden` otherwise. Drafts and private data
  must 404 for anyone else (`visible_to?`).
- **Never trust ids from the client for ownership.** The author is always `current_user`; never
  accept `user_id`, `admin` or counters from params. Use strong parameters with an explicit
  allow-list (`params.require(:post).permit(...)`).
- **Serializers decide what leaves the server.** Never render a model directly. Never expose
  `password_digest`, `token_digest`, `admin`, another user's email, or internal ids that grant
  access.
- **Tokens:** store only digests (see `Session`); compare with the digest lookup, never log raw
  tokens. Uploads are referenced by `Upload.id_for` (purpose-scoped signed ids), never by
  Active Storage's default `signed_id`.
- **SQL:** no string interpolation into SQL. Use bound parameters (`where("... ILIKE :q", q:)`)
  and `sanitize_sql_like` for LIKE patterns (see `Search`).
- **Uploads:** validate type by content (Marcel), size and pixel count before processing
  (see `Upload`).
- **Errors:** never return `exception.message` or backtraces to clients; `BaseController`
  logs them and returns a generic message.
- **Rate limits** stay on sign-up, sign-in and uploads; add one to any new endpoint that sends
  mail, creates accounts or stores files.
- **Secrets** come from environment variables (Render) or Rails credentials. Never commit
  `.env`, keys, tokens or connection strings, and never paste them into issues, PRs, logs or AI
  chats. New sensitive params go into `filter_parameter_logging.rb`.
- **CORS** stays an explicit allow-list (`CORS_ORIGINS`); no wildcard origins, no credentials.
- Brakeman and bundler-audit must pass; do not add ignore entries without a reviewed reason.

## 7. Clean code rules

- Small methods with one job and intention-revealing names; guard clauses over nested `if`s.
- No dead code, commented-out code, debug output (`puts`, `pp`, `binding.irb`) or TODOs without
  a Jira key (`# TODO(TS-42): ...`).
- Constants for limits and magic numbers (`Post::MAX_IMAGES`, `Upload::MAX_PIXELS`).
- Reuse existing helpers (`json_response`, `serialize`, `cursor_paginate`, `feed_includes`,
  `Search.terms`) instead of re-implementing them.
- Keep a change focused on its Jira issue; refactors that are not needed for it go in their own
  issue and PR.
- Tests cover the behaviour and the failure paths (401, 403, 404, 422), not just the happy path.
  Prefer fixtures and real requests over mocks; sign in with `sign_in_as(users(:linh))` and
  `headers: auth_headers(token)` (`test/test_helper.rb`).

## 8. Workflow

1. Every change has a Jira issue in project **TS**. Issue titles start with their number:
   `32 Add AGENTS.md, coding rules and a review skill for AI assistants`.
2. Branch from the latest `master`: `ts-<number>-<short-slug>` (e.g. `ts-26-follow-users`).
3. Commit subjects start with the key: `TS-26 Add the Follow model`.
4. PR title: `TS-<number> <summary>`; the body says what changed, how it was tested and links
   the Jira issue. Run `bin/ci` first; run the `ts-review` skill (`.claude/skills/ts-review`) on the
   diff before asking for a merge.
5. Merge with a merge commit after CI is green. CI deploys `master` to Render; check that the
   deploy is Live, then move the Jira issue to **Launch**.

Never push to `master` directly, never force-push shared branches, and never change
production data or secrets without the owner's explicit go-ahead. Production has no shell:
one-off work there is a rake task added to the "Production task" workflow's fixed list.
