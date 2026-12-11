require "test_helper"

# Tests the Content Security Policy header and the nonce on the page's own scripts.
class SecurityHeadersTest < ActionDispatch::IntegrationTest
  test "every page sends a Content Security Policy" do
    get login_path
    policy = response.headers["Content-Security-Policy"]
    assert policy, "no Content-Security-Policy header"
    assert_includes policy, "default-src 'self'"
    assert_includes policy, "object-src 'none'"
    assert_includes policy, "frame-ancestors 'none'"
    assert_match(/script-src 'self' 'nonce-[^']+'/, policy)
  end

  test "the page's own scripts carry the nonce" do
    get login_path
    nonce = response.headers["Content-Security-Policy"].to_s[/'nonce-([^']+)'/, 1]
    assert nonce, "no nonce in the policy"
    assert_select "script[nonce=?]", nonce, minimum: 2 # the theme script and the import map
  end
end
