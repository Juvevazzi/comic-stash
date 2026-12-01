require "test_helper"

# Tick your issues, against the Paper Moons fixtures: Ricardo owns #1, #2, #4
# and hunts #3; Ada owns #1; #5 isn't out yet.
class SeriesPicksTest < ActionDispatch::IntegrationTest
  test "issues you own are ticked and locked, and unreleased ones are locked" do
    sign_in_as users(:ricardo)
    get series_pick_path(series(:paper_moons))

    assert_response :success
    assert_select "input[name='issue_ids[]'][checked][disabled]", 3
    assert_select "input#pick-#{issues(:paper_moons_5).id}[disabled]:not([checked])"
  end

  test "ticked issues go into your stash as owned" do
    ada = users(:ada)
    sign_in_as ada

    assert_difference -> { ada.owned_issues.count }, 2 do
      post series_pick_path(series(:paper_moons)),
           params: { issue_ids: [ issues(:paper_moons_2).id, issues(:paper_moons_3).id ] }
    end
    assert_redirected_to comics_path(series: series(:paper_moons).id)
  end

  test "an issue from another series is ignored" do
    sign_in_as users(:ada)

    assert_no_difference -> { CollectionItem.count } do
      post series_pick_path(series(:paper_moons)), params: { issue_ids: [ issues(:night_signal_1).id ] }
    end
  end
end
