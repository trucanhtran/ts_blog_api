# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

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

  [
    [ 0, "3 ngày ở Đà Lạt chỉ với 2 triệu", "Lịch trình chi tiết: cà phê sáng ở Cầu Đất, chiều đi hồ Tuyền Lâm, tối ăn bánh căn." ],
    [ 1, "Hội An mùa mưa có gì vui?", "Mang áo mưa, đi bộ phố cổ buổi sáng sớm, thử cao lầu ở chợ." ],
    [ 0, "Góc làm việc nhỏ 4m² ở nhà", "Bàn gấp, đèn vàng và một chậu trầu bà là đủ có góc làm việc dễ chịu." ],
    [ 1, "Review 5 quán phở Hà Nội", "Phở Bát Đàn, phở Thìn, phở Lý Quốc Sư… quán nào hợp với bạn?" ],
    [ 0, "Skincare tối giản cho da dầu", "Ba bước: rửa mặt, dưỡng ẩm mỏng, chống nắng. Đừng dùng quá nhiều sản phẩm." ]
  ].each do |author_index, title, content|
    demo_users[author_index].posts.find_or_create_by!(title: title) { |post| post.content = content }
  end

  puts "Seeded #{User.count} users and #{Post.count} posts (password for demo users: password123)"
end
