class User < ApplicationRecord
  USERNAME_FORMAT = /\A[a-z0-9_.]+\z/

  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :comments, dependent: :nullify
  has_many :reactions, dependent: :nullify

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :username, with: ->(username) { username.strip.downcase }

  validates :name, presence: true, length: { maximum: 50 }
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :username, presence: true, uniqueness: true, length: { in: 3..30 },
    format: { with: USERNAME_FORMAT, message: "may only contain letters, numbers, underscores and dots" }
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
  validates :bio, length: { maximum: 300 }
end
