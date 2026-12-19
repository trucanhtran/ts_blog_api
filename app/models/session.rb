# A signed-in device. The client holds a random bearer token; only its
# SHA-256 digest is stored, so a database leak does not leak usable tokens.
class Session < ApplicationRecord
  IDLE_TIMEOUT = 30.days
  TOUCH_INTERVAL = 1.hour

  belongs_to :user

  before_validation { self.last_used_at ||= Time.current }

  class << self
    # Returns [session, raw_token]. The raw token is only available here.
    def start_for(user, ip_address: nil, user_agent: nil)
      token = SecureRandom.urlsafe_base64(32)
      session = user.sessions.create!(
        token_digest: digest(token),
        ip_address: ip_address,
        user_agent: user_agent&.truncate(255)
      )
      [ session, token ]
    end

    def find_active_by_token(token)
      return if token.blank?

      session = find_by(token_digest: digest(token))
      return unless session

      if session.expired?
        session.destroy
        return
      end

      session.touch(:last_used_at) if session.last_used_at < TOUCH_INTERVAL.ago
      session
    end

    def digest(token)
      Digest::SHA256.hexdigest(token)
    end
  end

  def expired?
    last_used_at < IDLE_TIMEOUT.ago
  end
end
