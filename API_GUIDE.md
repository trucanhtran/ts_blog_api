# API Structure Guide

Cấu trúc API chuẩn cho ứng dụng Rails. Bạn có thể sao chép mô hình này cho các resource khác.
Danh sách endpoint và format request/response đầy đủ: [API_SETUP_EXAMPLE.md](API_SETUP_EXAMPLE.md).

## Folder Structure

```
app/
├── controllers/
│   ├── api/
│   │   ├── base_controller.rb          # Base class cho mọi API controller
│   │   └── v1/
│   │       ├── registrations_controller.rb  # POST /auth/sign_up
│   │       ├── sessions_controller.rb       # POST /auth/sign_in, DELETE /auth/sign_out
│   │       ├── me_controller.rb             # GET /me
│   │       ├── posts_controller.rb          # Notes (lọc theo ?topic=)
│   │       ├── likes_controller.rb          # POST/DELETE /posts/:id/like
│   │       ├── uploads_controller.rb        # POST /uploads (ảnh)
│   │       ├── topics_controller.rb         # GET /topics
│   │       └── comments_controller.rb       # Comments (lồng trong posts)
│   └── concerns/
│       ├── authentication.rb           # Bearer token, Current.user
│       └── cursor_pagination.rb        # Phân trang bằng cursor
├── models/
│   ├── current.rb                      # Current.session / Current.user cho mỗi request
│   ├── session.rb                      # Token đăng nhập (chỉ lưu SHA-256 digest)
│   ├── upload.rb                       # Kiểm tra & lưu ảnh upload, upload id riêng
│   ├── topic.rb                        # Chủ đề (seed sẵn)
│   └── user.rb, post.rb, comment.rb, reaction.rb
└── serializers/
    ├── user_serializer.rb              # Hồ sơ công khai
    ├── current_user_serializer.rb      # Thêm email, chỉ cho chính chủ
    ├── post_serializer.rb              # Note trong feed (cover, liked, topic)
    ├── post_detail_serializer.rb       # + images (và upload_id cho tác giả)
    ├── topic_serializer.rb
    └── comment_serializer.rb
```

## Các file trong cấu trúc

### 1. BaseController (`app/controllers/api/base_controller.rb`)

- Error handling: 400 / 404 / 500 (500 chỉ trả `"Internal server error"`, chi tiết nằm trong log)
- `json_response`, `serialize`, `render_errors` (422), `render_forbidden` (403)
- Include `Authentication` và `CursorPagination`

### 2. Authentication (`app/controllers/concerns/authentication.rb`)

- Mặc định **mọi action đều cần đăng nhập** (`Authorization: Bearer <token>`)
- Mở cho khách: `allow_unauthenticated_access only: %i[index show]`
- Action công khai vẫn nhận ra user nếu có token hợp lệ (`current_user` có thể là `nil`)
- Quyền sở hữu kiểm tra trong model: `post.editable_by?(current_user)`, `post.removable_by?(current_user)`

### 3. CursorPagination (`app/controllers/concerns/cursor_pagination.rb`)

```ruby
posts, meta = cursor_paginate(Post.published.includes(:user))           # mới nhất trước
comments, meta = cursor_paginate(@post.comments, direction: :asc)         # cũ nhất trước
json_response({ data: serialize(posts, each_serializer: PostSerializer), meta: meta })
```

- `per_page` mặc định 20, giới hạn 1–100
- `meta.next_cursor` là chuỗi mờ (opaque); `null` khi hết dữ liệu
- Không dùng `offset` / `page`: feed không bị trùng hay sót bài khi có bài mới

### 4. Serializers (`app/serializers/`)

- Format dữ liệu response, ngăn lộ field nhạy cảm (`password_digest`, `admin`, email của người khác)
- Tác giả được nhúng dưới key `author` bằng `UserSerializer`

## Setup Routes

```ruby
namespace :api do
  namespace :v1 do
    scope :auth do
      post "sign_up", to: "registrations#create"
      post "sign_in", to: "sessions#create"
      delete "sign_out", to: "sessions#destroy"
    end

    get "me", to: "me#show"

    resources :topics, only: :index
    resources :uploads, only: :create

    resources :posts do
      resource :like, only: %i[create destroy]
      resources :comments, shallow: true
    end
  end
end
```

## Quick Examples

**Đăng nhập và lấy token:**

```bash
curl -X POST http://localhost:3000/api/v1/auth/sign_in \
  -H "Content-Type: application/json" \
  -d '{"email": "linh@example.com", "password": "password123"}'
```

**Feed (trang đầu, rồi trang tiếp theo):**

```bash
curl "http://localhost:3000/api/v1/posts?per_page=20"
```

```bash
curl "http://localhost:3000/api/v1/posts?per_page=20&cursor=eyJpZCI6NX0"
```

**Tạo note:**

```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"post": {"title": "...", "content": "...", "published": true}}'
```

**Bình luận:**

```bash
curl -X POST http://localhost:3000/api/v1/posts/1/comments \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"comment": {"content": "Hay quá!"}}'
```

## Response Format

**List:**

```json
{
  "data": [...],
  "meta": { "next_cursor": "eyJpZCI6NX0", "per_page": 20 }
}
```

**Error (4xx/5xx):**

```json
{ "error": "Resource not found" }
```

hoặc (422):

```json
{ "errors": ["Title can't be blank"] }
```

## Điều gì cần làm khi thêm resource mới

1. **Tạo Model + migration**

   ```bash
   docker compose run --rm web bin/rails g model Collection user:references name:string
   docker compose run --rm web bin/rails db:migrate
   ```

2. **Tạo Serializer** (`app/serializers/collection_serializer.rb`)

3. **Tạo Controller** (`app/controllers/api/v1/collections_controller.rb`)
   - Kế thừa `Api::BaseController`
   - `allow_unauthenticated_access` cho action công khai (nếu có)
   - List dùng `cursor_paginate`
   - Update/destroy kiểm tra quyền sở hữu, trả `render_forbidden` nếu không phải chủ

4. **Thêm routes** trong `config/routes.rb`

5. **Viết test** trong `test/integration/api/v1/` (request) và `test/models/`
   - Đăng nhập trong test: `token = sign_in_as(users(:linh))`, rồi `headers: auth_headers(token)`

6. **Chạy CI local rồi commit:**

   ```bash
   docker compose run --rm web bin/ci
   ```

---

**Notes:**

- Luôn inherit từ `Api::BaseController`
- Không bao giờ nhận `user_id` từ params: tác giả luôn là `current_user`
- Serialize responses với Serializer
- Không trả `exception.message` cho client
- Ảnh: upload trước (`POST /uploads`), gắn vào note bằng `image_ids`. Không nhận `signed_id` mặc định của Active Storage (nó lộ trong URL ảnh công khai)
- Feed: luôn `includes(:user, :topic, images_attachments: :blob)` để tránh N+1
