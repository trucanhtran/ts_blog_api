# OpenAPI Generator - Quick Start Guide

## ✅ Setup hoàn tất!

OpenAPI Generator đã được cài đặt và sẵn sàng sử dụng.

## 🚀 Sử dụng nhanh

### 1. Validate Swagger file
```bash
make openapi-validate
```

### 2. Generate TypeScript Client
```bash
make openapi-generate-typescript
```

Client sẽ được tạo tại: `clients/typescript/`

### 3. Generate tất cả clients (TypeScript, JavaScript, Ruby, Python)
```bash
make openapi-generate-all
```

## 📁 Cấu trúc đã tạo

```
ts_blog_api/
├── swagger/v1/swagger.yaml          ✅ OpenAPI spec (đã validate)
├── clients/                         ✅ Generated clients
│   └── typescript/                  ✅ TypeScript client (đã generate)
│       ├── api.ts                   - API classes
│       ├── models/                  - TypeScript models
│       ├── docs/                    - Documentation
│       └── package.json             - NPM package
├── Makefile                         ✅ Docker commands
├── package.json                     ✅ NPM scripts (cần Java 11+)
├── openapitools.json               ✅ Generator config
└── OPENAPI_SETUP.md                ✅ Full documentation
```

## 💡 Sử dụng TypeScript Client

### Install
```bash
cd clients/typescript
npm install
npm run build
```

### Sử dụng trong project
Mỗi tag trong swagger là một class (`AuthApi`, `PostsApi`, `LikesApi`, `CommentsApi`,
`TopicsApi`, `UploadsApi`); mỗi `operationId` là một method.

```typescript
import { Configuration, AuthApi, PostsApi, LikesApi, UploadsApi } from './clients/typescript';

let token: string | undefined;
const config = new Configuration({
  basePath: 'http://localhost:3000',
  accessToken: () => token ?? '', // gửi Authorization: Bearer <token>
});

// Đăng nhập: trả về { token, user }
const { data: auth } = await new AuthApi(config).signIn({
  signInInput: { email: 'linh@example.com', password: 'password123' },
});
token = auth.token;

// Feed: { data, meta: { next_cursor, per_page } }
const posts = new PostsApi(config);
const { data: page } = await posts.listPosts({ topic: 'travel', perPage: 20 });
const next = page.meta.next_cursor
  ? await posts.listPosts({ cursor: page.meta.next_cursor })
  : null;

// Upload ảnh rồi tạo note (ảnh đầu tiên là ảnh bìa)
const { data: upload } = await new UploadsApi(config).createUpload({ file });
const { data: note } = await posts.createPost({
  postInput: {
    post: { title: '3 ngày ở Đà Lạt', content: '…', topic: 'travel', image_ids: [upload.signed_id] },
  },
});

// Like / bỏ like
await new LikesApi(config).likePost({ postId: note.id });
```

## 🔧 Commands

### Docker (Recommended - không cần Java)
```bash
make help                           # Xem tất cả commands
make openapi-validate              # Validate spec
make openapi-generate-typescript   # Generate TypeScript
make openapi-generate-javascript   # Generate JavaScript
make openapi-generate-ruby         # Generate Ruby
make openapi-generate-python       # Generate Python
make openapi-generate-all          # Generate tất cả
```

### NPM (Cần Java 11+)
```bash
npm run openapi:validate
npm run openapi:generate:typescript
npm run openapi:generate:javascript
npm run openapi:generate:ruby
npm run openapi:generate:python
npm run openapi:generate:all
```

## ⚠️ Lưu ý quan trọng

### swagger.yaml được sinh từ spec, đừng sửa tay
`swagger/v1/swagger.yaml` được tạo từ các request spec trong `spec/requests` (rswag).
Mỗi spec gọi API thật và kiểm tra response khớp schema, nên tài liệu không lệch khỏi code.

```bash
docker compose exec -e RAILS_ENV=test web bundle exec rspec          # chạy spec
docker compose exec -e RAILS_ENV=test web bin/rails rswag:specs:swaggerize  # sinh lại swagger.yaml
```

CI báo lỗi nếu `swagger.yaml` chưa được sinh lại sau khi đổi API. Schema dùng chung nằm
trong `spec/swagger_helper.rb`; mỗi endpoint có `operationId` (tên method trong client).

### Xem tài liệu
Swagger UI: http://localhost:3000/api-docs (chỉ có ở development).

## 📚 Tài liệu đầy đủ

Xem file `OPENAPI_SETUP.md` để biết thêm chi tiết về:
- Cài đặt chi tiết
- Customization
- Tất cả generators có sẵn (50+ languages)
- CI/CD integration
- Troubleshooting

## 🎯 Next Steps

Đã có: `operationId` và `servers` cho mọi endpoint, schema dùng chung, và CI kiểm tra
`swagger.yaml` khớp với API (`.github/workflows/ci.yml`).

1. **Publish clients**:
   - TypeScript: Publish to NPM (FE đang dùng bản đóng gói trong `vendor/`)
   - Ruby: Publish to RubyGems
   - Python: Publish to PyPI

2. **Tích hợp vào CI/CD**:
   - Auto-generate client khi swagger.yaml thay đổi
   - Auto-publish clients

## 🔗 Resources

- [OpenAPI Generator Docs](https://openapi-generator.tech/)
- [TypeScript Axios Generator](https://openapi-generator.tech/docs/generators/typescript-axios)
- [All Generators](https://openapi-generator.tech/docs/generators)
