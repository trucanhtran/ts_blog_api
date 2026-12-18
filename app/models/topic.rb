class Topic < ApplicationRecord
  # Reference data, seeded in every environment (see db/seeds.rb). Slugs are
  # used by the web app's topic chips and in GET /posts?topic=<slug>.
  DEFAULTS = [
    [ "travel", "Du lịch" ],
    [ "food", "Ẩm thực" ],
    [ "beauty", "Làm đẹp" ],
    [ "fashion", "Thời trang" ],
    [ "home", "Nhà cửa" ],
    [ "books", "Đọc sách" ],
    [ "study", "Học tập" ],
    [ "pets", "Thú cưng" ],
    [ "health", "Sức khoẻ" ],
    [ "tech", "Công nghệ" ]
  ].freeze

  has_many :posts, dependent: :nullify

  scope :ordered, -> { order(:position, :id) }

  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9-]+\z/ }
  validates :name, presence: true

  def self.seed_defaults!
    DEFAULTS.each_with_index do |(slug, name), position|
      find_or_initialize_by(slug: slug).update!(name: name, position: position)
    end
  end
end
