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
| 400 | `{ "error": "..." }` | Missing request body key, malformed cursor, unknown feed |
| 401 | `{ "error": "Unauthorized" }` | Missing, invalid or expired token |
| 403 | `{ "error": "Forbidden" }` | Signed in but not allowed (not the author) |
| 404 | `{ "error": "Resource not found" }` | Unknown id, or someone else's draft |
| 422 | `{ "errors": ["Title can't be blank"] }` | Validation failed |
| 429 | `{ "error": "Too many requests. Try again later." }` | Sign-in, sign-up or upload rate limit |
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

### `PATCH /me` (auth)

```json
{ "user": { "name": "Linh An", "username": "linh.an", "bio": "...", "avatar_id": "<signed_id>" } }
```

Send only what changes; same rules as sign-up, `bio` at most 300 characters.
`avatar_id` is a `signed_id` from `POST /uploads` (uploaded by you), or `null`
to remove the avatar. Response `200`: the user as in `GET /me`, `422` with
`errors` otherwise. `avatar_url` (everywhere a user appears) is a 256×256
crop, or `null`.

### `GET /me/likes` (auth)

Notes you liked, most recently liked first, cursor-paginated like the feed.
Others' drafts are left out.

## Users and search

| Method and path | Auth | Notes |
| --- | --- | --- |
| `GET /users/:username` | — | Public profile (no `email`) plus `posts_count` (published notes) and `likes_count` (likes on them). `404` if unknown |
| `GET /users/:username/posts` | — | Their published notes, newest first; the user also gets their drafts |
| `GET /users?q=` | — | People whose name or username matches. `q` is required (`400`) |
| `GET /posts?q=` | — | Notes whose title or content matches; combines with `topic`. `meta.total` is the number of matches |

Search ignores case and Vietnamese accents (`da lat` finds “Đà Lạt”, with the
PostgreSQL `unaccent` extension). Every word must match, in any order; at most
5 words are used. Results are newest first.

## Topics

### `GET /topics`

```json
{ "data": [ { "slug": "travel", "name": "Du lịch" }, { "slug": "food", "name": "Ẩm thực" } ] }
```

Slugs: `travel`, `food`, `beauty`, `fashion`, `home`, `books`, `study`, `pets`,
`health`, `tech`. They are seeded in every environment (`bin/rails db:seed`).

## Uploads

### `POST /uploads` (auth)

Upload each image first, as `multipart/form-data` with the field `file`, then
attach the returned `signed_id`s to a note. JPEG, PNG or WebP, at most 10 MB and
40 megapixels. The type is read from the file's bytes.

```bash
curl -X POST http://localhost:3000/api/v1/uploads \
  -H "Authorization: Bearer $TOKEN" \
  -F "file=@photo.jpg"
```

Response `201`:

```json
{
  "signed_id": "eyJfcmFpbHMi...",
  "url": "http://localhost:3000/rails/active_storage/representations/redirect/...",
  "width": 1080, "height": 1440,
  "content_type": "image/jpeg", "byte_size": 482113
}
```

`url` is a preview at feed size. `signed_id` works for 24 hours, only for the
user who uploaded it, and only for one note. Errors: `422` with `errors`.

## Notes (posts)

A note in the feed:

```json
{
  "id": 6,
  "title": "3 ngày ở Đà Lạt chỉ với 2 triệu",
  "content": "Lịch trình chi tiết...",
  "summary": "Lịch trình chi tiết...",
  "word_count": 18,
  "published": true,
  "topic": { "slug": "travel", "name": "Du lịch" },
  "cover": { "url": "http://localhost:3000/rails/active_storage/representations/redirect/...", "width": 1080, "height": 1440 },
  "likes_count": 12,
  "liked": false,
  "saved": false,
  "comments_count": 3,
  "created_at": "2026-12-18T08:47:09.400Z",
  "updated_at": "2026-12-18T08:47:09.400Z",
  "author": { "id": 2, "username": "linh.an", "name": "Linh An", "bio": null, "avatar_url": null, "created_at": "..." }
}
```

- `cover` is the first image at feed size (at most 600 px wide), or `null` for a
  text-only note. `width` and `height` are the original image's, so the client
  can lay out the masonry grid before the image loads.
- `liked` is for the signed-in user (`false` when signed out). `saved` is always
  `false` until collections arrive.
- `GET /posts/:id` (and create/update responses) add `images`: every image in
  order at detail size (at most 1440 px), each `{ url, width, height }`. For the
  note's author each image also has `upload_id`, to keep it in `PATCH`.

| Method and path | Auth | Notes |
| --- | --- | --- |
| `GET /posts` | — | Published notes, newest first, cursor-paginated. `?topic=<slug>` filters by topic. `?q=` searches (see Users and search). `?feed=` other than `for_you` is `400` for now |
| `GET /posts/:id` | — | Drafts (`published: false`) are visible only to their author |
| `POST /posts` | yes | Body below. The author is always the signed-in user |
| `PATCH /posts/:id` | author | Same body; send only what changes |
| `DELETE /posts/:id` | author or admin | Also deletes the note's comments, likes and images |
| `POST /posts/:id/like` | yes | Idempotent. `200 { "liked": true, "likes_count": 13 }` |
| `DELETE /posts/:id/like` | yes | Idempotent. `200 { "liked": false, "likes_count": 12 }` |

Create or update body:

```json
{
  "post": {
    "title": "3 ngày ở Đà Lạt",
    "content": "...",
    "published": true,
    "topic": "travel",
    "image_ids": ["<signed_id from POST /uploads>", "..."]
  }
}
```

- `title`: required, at most 100 characters. `content`: at most 10,000.
- `published` defaults to `true`; `false` saves a draft.
- `topic`: a topic slug, or `null` for none. An unknown slug is `422`.
- `image_ids`: at most 9, in display order (the first is the cover). On
  `PATCH` it replaces the whole set: send the `upload_id`s of images to keep,
  in the new order, plus new uploads. Leave it out to keep the images.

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
