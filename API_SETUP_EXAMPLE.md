# API v1 — Endpoint reference

Base URL: `http://localhost:3000/api/v1`. Every request and response is JSON.

## Conventions

**Authentication.** Sign up or sign in to get a token, then send it on every
request that needs a user:

```
Authorization: Bearer <token>
```

Tokens do not expire while in use; a token unused for 30 days stops working.
Signing out revokes only the token that made the request (one per device).
The server stores a SHA-256 digest of each token, never the token itself.

**Pagination (cursor).** List endpoints return:

```json
{
  "data": [ ... ],
  "meta": { "next_cursor": "eyJpZCI6NX0", "per_page": 20 }
}
```

Pass `meta.next_cursor` back as `?cursor=` to get the next page. When
`next_cursor` is `null` there are no more items. `per_page` defaults to 20 and
is clamped to 1–100. The cursor is opaque: do not build or parse it.

**Errors.**

| Status | Body | When |
| --- | --- | --- |
| 400 | `{ "error": "..." }` | Missing request body key, malformed cursor |
| 401 | `{ "error": "Unauthorized" }` | Missing, invalid or expired token |
| 403 | `{ "error": "Forbidden" }` | Signed in but not allowed (not the author) |
| 404 | `{ "error": "Resource not found" }` | Unknown id, or someone else's draft |
| 422 | `{ "errors": ["Title can't be blank"] }` | Validation failed |
| 429 | `{ "error": "Too many requests. Try again later." }` | Sign-in/sign-up rate limit |
| 500 | `{ "error": "Internal server error" }` | Unexpected error (details only in logs) |

## Auth

### `POST /auth/sign_up`

```bash
curl -X POST http://localhost:3000/api/v1/auth/sign_up \
  -H "Content-Type: application/json" \
  -d '{"user": {"username": "linh.an", "name": "Linh An", "email": "linh@example.com", "password": "password123"}}'
```

`username`: 3–30 characters, letters, numbers, `_` and `.`, stored lowercase.
`password`: 8–72 characters. Response `201`:

```json
{
  "token": "q9Yk...",
  "user": {
    "id": 1, "username": "linh.an", "name": "Linh An", "bio": null,
    "avatar_url": null, "created_at": "2026-12-18T08:47:09.171Z",
    "email": "linh@example.com"
  }
}
```

### `POST /auth/sign_in`

```bash
curl -X POST http://localhost:3000/api/v1/auth/sign_in \
  -H "Content-Type: application/json" \
  -d '{"email": "linh@example.com", "password": "password123"}'
```

Response `200` has the same shape as sign up. Wrong email or password: `401`
with the same message either way.

### `DELETE /auth/sign_out` (auth)

Response `204`.

### `GET /me` (auth)

Response `200`: the signed-in user, including `email`.

## Notes (posts)

A note object:

```json
{
  "id": 6,
  "title": "3 ngày ở Đà Lạt chỉ với 2 triệu",
  "content": "Lịch trình chi tiết...",
  "summary": "Lịch trình chi tiết...",
  "word_count": 18,
  "published": true,
  "comments_count": 0,
  "created_at": "2026-12-18T08:47:09.400Z",
  "updated_at": "2026-12-18T08:47:09.400Z",
  "author": { "id": 2, "username": "linh.an", "name": "Linh An", "bio": null, "avatar_url": null, "created_at": "..." }
}
```

Photos (with `width`/`height` for the masonry grid), likes and saves arrive in
Sprint 1.

| Method and path | Auth | Notes |
| --- | --- | --- |
| `GET /posts` | — | Published notes, newest first, cursor-paginated |
| `GET /posts/:id` | — | Drafts (`published: false`) are visible only to their author |
| `POST /posts` | yes | Body `{ "post": { "title", "content", "published" } }`; `published` defaults to `true`; the author is always the signed-in user |
| `PATCH /posts/:id` | author | Same body as create |
| `DELETE /posts/:id` | author or admin | Also deletes the note's comments |

`title`: required, at most 100 characters. `content`: at most 10,000.

## Comments

| Method and path | Auth | Notes |
| --- | --- | --- |
| `GET /posts/:post_id/comments` | — | Oldest first, cursor-paginated |
| `POST /posts/:post_id/comments` | yes | Body `{ "comment": { "content" } }` |
| `GET /comments/:id` | — | |
| `PATCH /comments/:id` | comment author | Body `{ "comment": { "content" } }` |
| `DELETE /comments/:id` | comment author, note author or admin | |

`content`: required, at most 2,000 characters. A comment's `author` is `null`
if that user deleted their account.

## CORS

Browsers may call `/api/*` from the origins in `CORS_ORIGINS` (comma-separated).
Outside production the default is the web app on `http://localhost:3001`.
