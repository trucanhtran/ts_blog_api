require "test_helper"

class SessionTest < ActiveSupport::TestCase
  test "stores only a digest of the token" do
    session, token = Session.start_for(users(:linh), ip_address: "127.0.0.1", user_agent: "test")

    assert token.length >= 40
    assert_equal Digest::SHA256.hexdigest(token), session.token_digest
    assert_not_equal token, session.token_digest
  end

  test "finds an active session by token" do
    session, token = Session.start_for(users(:linh))

    assert_equal session, Session.find_active_by_token(token)
    assert_nil Session.find_active_by_token("not-a-token")
    assert_nil Session.find_active_by_token(nil)
  end

  test "expires and deletes sessions idle for too long" do
    session, token = Session.start_for(users(:linh))
    session.update_column(:last_used_at, (Session::IDLE_TIMEOUT + 1.day).ago)

    assert_nil Session.find_active_by_token(token)
    assert_not Session.exists?(session.id)
  end
end
