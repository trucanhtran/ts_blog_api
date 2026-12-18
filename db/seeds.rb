# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# Topics are reference data: every environment needs them.
Topic.seed_defaults!

# Demo data for local development only.
if Rails.env.development?
  demo_users = [
    { username: "linh.an", name: "Linh An", email: "linh@example.com" },
    { username: "minh_tran", name: "Minh Trần", email: "minh@example.com" }
  ].map do |attrs|
    User.find_or_create_by!(email: attrs[:email]) do |user|
      user.assign_attributes(attrs.merge(password: "password123"))
    end
  end

  # Soft gradient placeholders so the feed has covers of different shapes.
  demo_image = lambda do |width, height, rgb, user|
    ramp = Vips::Image.grey(width, height) * 0.25 + 0.75
    jpeg = (ramp.bandjoin([ ramp, ramp ]) * rgb).cast(:uchar).copy(interpretation: :srgb).write_to_buffer(".jpg", Q: 85)
    ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new(jpeg), filename: "demo.jpg", content_type: "image/jpeg",
      metadata: { "uploader_id" => user.id }
    ).tap(&:analyze)
  end

  [
    [ 0, "travel", [ [ 1080, 1440 ], [ 1080, 1080 ] ], [ 255, 214, 224 ], "3 ngày ở Đà Lạt chỉ với 2 triệu", "Lịch trình chi tiết: cà phê sáng ở Cầu Đất, chiều đi hồ Tuyền Lâm, tối ăn bánh căn." ],
    [ 1, "travel", [ [ 1440, 1080 ] ], [ 214, 232, 255 ], "Hội An mùa mưa có gì vui?", "Mang áo mưa, đi bộ phố cổ buổi sáng sớm, thử cao lầu ở chợ." ],
    [ 0, "home", [ [ 1080, 1350 ] ], [ 236, 230, 220 ], "Góc làm việc nhỏ 4m² ở nhà", "Bàn gấp, đèn vàng và một chậu trầu bà là đủ có góc làm việc dễ chịu." ],
    [ 1, "food", [ [ 1080, 1620 ], [ 1080, 1350 ], [ 1080, 1080 ] ], [ 255, 236, 214 ], "Review 5 quán phở Hà Nội", "Phở Bát Đàn, phở Thìn, phở Lý Quốc Sư… quán nào hợp với bạn?" ],
    [ 0, "beauty", [ [ 1080, 1080 ] ], [ 236, 224, 255 ], "Skincare tối giản cho da dầu", "Ba bước: rửa mặt, dưỡng ẩm mỏng, chống nắng. Đừng dùng quá nhiều sản phẩm." ]
  ].each do |author_index, topic_slug, sizes, rgb, title, content|
    author = demo_users[author_index]
    post = author.posts.find_or_create_by!(title: title) { |new_post| new_post.content = content }
    post.topic ||= Topic.find_by!(slug: topic_slug)
    post.image_blobs = sizes.map { |width, height| demo_image.call(width, height, rgb, author) } unless post.images.attached?
    post.save!
  end

  puts "Seeded #{User.count} users and #{Post.count} posts (password for demo users: password123)"
end
