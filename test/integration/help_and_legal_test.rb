require "test_helper"

# Branded error pages.
class HelpAndLegalTest < ActionDispatch::IntegrationTest
  test "error pages show the right status and message" do
    { "/404" => [ 404, "This issue isn’t in the run" ],
      "/422" => [ 422, "We couldn’t save that" ],
      "/500" => [ 500, "We dropped the long box" ] }.each do |path, (status, headline)|
      get path
      assert_response status
      assert_select "h1", headline
      assert_select "header.cs-public-header"
    end
  end

    test "the 500 page gives a reference to quote" do
    get "/500"
    assert_select ".cs-error-text", /include this reference/
  end
end
