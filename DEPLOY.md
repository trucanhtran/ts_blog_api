# Deploy miễn phí: Render + Neon + Supabase Storage + Vercel

| Phần | Dịch vụ | Ghi chú |
|---|---|---|
| API Rails (repo này) | Render, gói Free, chạy `Dockerfile` | Ngủ sau 15 phút không có request; request đầu tiên chờ ~1 phút |
| Postgres | Neon, gói Free | Không hết hạn; compute tự ngủ và tự dậy |
| Ảnh (Active Storage) | Supabase Storage (S3) hoặc Cloudflare R2 | Supabase: 1 GB, không cần thẻ. R2: 10 GB, cần thẻ |
| Web app (ts_blog_fe) | Vercel, gói Hobby | |

Redis không bắt buộc: khi không có `REDIS_URL`, production dùng cache trong bộ nhớ
(rate limit reset khi server khởi động lại) và Action Cable `async`.

Làm theo thứ tự dưới đây. Ghi lại các giá trị in **đậm**, các bước sau cần dùng.

## 1. Neon (Postgres)

1. Đăng ký <https://neon.tech>, tạo project, region **AWS Asia Pacific (Singapore)**
   (cùng vùng với Render để nhanh hơn), Postgres 17 hoặc 18 (đã thử với 18 trên Neon: có sẵn `unaccent`).
2. Ở **Connect**, tắt **Connection pooling** rồi copy connection string.
   Đó là **`DATABASE_URL`**, dạng
   `postgresql://user:pass@ep-xxx.ap-southeast-1.aws.neon.tech/neondb?sslmode=require`.

   Dùng chuỗi kết nối trực tiếp (không có `-pooler`): migration và prepared
   statement của Rails không hợp với pooler chế độ transaction.

Không cần tạo bảng: lần chạy đầu, API tự chạy `db:prepare` (tạo schema, bật
`unaccent`, seed danh sách chủ đề).

## 2. Nơi lưu ảnh (chọn một)

### Supabase Storage (không cần thẻ)

1. Đăng ký <https://supabase.com>, tạo project, region **Southeast Asia (Singapore)**.
2. **Storage → New bucket**, tên `ts-blog-uploads`, để **private** (API ký URL tạm thời).
3. **Project Settings → Storage → S3 Connection**: bật S3, copy **Endpoint** và **Region**.
   Ở **S3 Access Keys → New access key**, copy **Access key ID** và **Secret access key**
   (secret chỉ hiện một lần).

| Biến | Giá trị |
|---|---|
| `S3_ENDPOINT` | `https://<project-ref>.storage.supabase.co/storage/v1/s3` |
| `S3_REGION` | ví dụ `ap-southeast-1` |
| `S3_BUCKET` | `ts-blog-uploads` |
| `S3_ACCESS_KEY_ID` / `S3_SECRET_ACCESS_KEY` | key vừa tạo |

Lưu ý: project Supabase free bị tạm dừng sau khoảng 1 tuần không hoạt động; khi đó
ảnh không tải được cho tới khi bấm **Restore** trên dashboard.

### Cloudflare R2 (cần thẻ, 10 GB)

**R2 → Create bucket** `ts-blog-uploads`, rồi **Manage R2 API Tokens → Create API token**
(quyền Object Read & Write, chỉ bucket này).

| Biến | Giá trị |
|---|---|
| `S3_ENDPOINT` | `https://<account-id>.r2.cloudflarestorage.com` |
| `S3_REGION` | `auto` |
| `S3_BUCKET` | `ts-blog-uploads` |
| `S3_ACCESS_KEY_ID` / `S3_SECRET_ACCESS_KEY` | từ API token |

## 3. Render (API)

1. Đăng ký <https://render.com> bằng GitHub và cho phép Render đọc repo `ts_blog_api`.
2. **New → Blueprint**, chọn repo `ts_blog_api`, branch `master`.
   Render đọc `render.yaml` và hỏi các biến `sync: false`:
   - `DATABASE_URL`: từ bước 1.
   - `S3_*`: từ bước 2.
   - `APP_URL`: `https://ts-blog-api.onrender.com` (sửa lại cho đúng URL thật sau khi tạo,
     nếu Render thêm hậu tố vào tên).
   - `CORS_ORIGINS`: tạm điền `https://ts-blog.vercel.app`, sửa ở bước 5.
3. Đợi build xong (lần đầu ~5–10 phút). Kiểm tra `https://<api>/up` trả về trang xanh
   và `https://<api>/api/v1/topics` trả về danh sách chủ đề.

`SECRET_KEY_BASE` được Render tự sinh; không cần `RAILS_MASTER_KEY`.

## 4. Vercel (web app)

1. Đăng ký <https://vercel.com> bằng GitHub, **Add New → Project**, import repo `ts_blog_fe`.
   Framework: Next.js, giữ nguyên lệnh build.
2. **Environment Variables**:

   | Biến | Giá trị |
   |---|---|
   | `NEXT_PUBLIC_API_URL` | `https://<api>.onrender.com/api/v1` |
   | `NEXT_PUBLIC_USE_MOCKS` | `false` |
   | `NEXT_PUBLIC_APP_URL` | `https://<project>.vercel.app` |

3. Deploy. Vercel build từ nhánh mặc định của repo (`master`); kiểm tra
   **Settings → Git → Production Branch** là `master`.

Biến `NEXT_PUBLIC_*` được nhúng lúc build: đổi giá trị thì phải Redeploy.

## 5. Nối hai bên

Trên Render, **Environment** của `ts-blog-api`: đặt `CORS_ORIGINS` đúng domain Vercel
(không có `/` ở cuối, nhiều domain thì cách nhau bằng dấu phẩy) và `APP_URL` đúng URL
Render. Lưu lại, Render tự deploy lại.

Mở web app, đăng ký tài khoản, đăng một note có ảnh để kiểm tra cả DB lẫn storage.

## 6. Tự deploy sau khi CI pass

Render không tự deploy khi push (`autoDeploy: false`). Job `deploy` trong
`.github/workflows/ci.yml` gọi Deploy Hook của Render khi lint, security và test trên
`master` đều pass:

1. Render → `ts-blog-api` → **Settings → Deploy Hook**: copy URL (giữ bí mật).
2. GitHub → repo `ts_blog_api` → **Settings → Secrets and variables → Actions →
   New repository secret**: tên `RENDER_DEPLOY_HOOK`, giá trị là URL vừa copy.
3. Render → **Settings → Build & Deploy → Auto-Deploy**: chọn **Off**, để mỗi commit
   chỉ deploy một lần.

Chưa có secret thì job `deploy` chỉ báo warning và bỏ qua; CI vẫn xanh.

## 7. Chạy rake task trên production (thay cho SSH)

Render free không có shell. Workflow **Production task** (`.github/workflows/production-task.yml`)
chạy một task trong danh sách cố định ngay trên GitHub Actions, nối thẳng vào Neon và Supabase:

| Task | Làm gì |
|---|---|
| `demo:seed` | Tạo user, note, like và comment demo từ `db/demo/demo.yml` (email `@example.com`, mật khẩu `DEMO_PASSWORD`). Chạy lại chỉ thêm phần còn thiếu. |
| `demo:cleanup` | Xoá mọi tài khoản `@example.com` cùng note, ảnh, like, comment. Phải gõ `delete-demo-data` vào ô *confirm*. |

Cài một lần:

1. GitHub → `ts_blog_api` → **Settings → Environments → New environment** tên `production`.
   Nên bật **Required reviewers** (chọn chính bạn) để mỗi lần chạy phải bấm duyệt.
2. Trong environment đó, thêm **Environment secrets** với đúng giá trị đang có trên Render →
   Environment: `DATABASE_URL`, `SECRET_KEY_BASE`, `APP_URL`, `S3_ENDPOINT`, `S3_REGION`,
   `S3_BUCKET`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, và `DEMO_PASSWORD` (mật khẩu cho
   tài khoản demo).

Chạy: **Actions → Production task → Run workflow**, chọn task. Chạy ở máy mình cũng được (đặt
`DEMO_IMAGES_DIR` để dùng ảnh trong một thư mục, `DEMO_FILE` để dùng file YAML khác):

```bash
docker compose run --rm --env-file .env.production.local -e RAILS_ENV=production web bin/rails demo:seed
```

`.env.production.local` chứa các biến ở bước 2, chỉ nằm trên máy bạn (đã có trong `.gitignore`).

## Xử lý sự cố

- **Web báo lỗi mạng / CORS**: `CORS_ORIGINS` phải trùng khớp origin trên thanh địa chỉ
  (gồm `https://`, không có `/` cuối). Domain preview của Vercel (`*-git-*.vercel.app`)
  không nằm trong danh sách.
- **Request đầu tiên rất chậm**: API đang ngủ (Render free) và Neon đang dậy. Bình thường.
- **Ảnh lỗi 500**: xem **Logs** trên Render; thường do sai `S3_ENDPOINT`, region hoặc key.
- **Build hết RAM / quá lâu**: xem log build trên Render; có thể bấm
  **Manual Deploy → Clear build cache & deploy**.
