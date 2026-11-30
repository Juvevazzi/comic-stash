require "test_helper"

# View issue, from the fixtures: Ricardo owns Paper Moons #1 (which has its
# Metron details), #2 and #4, and is hunting #3.
class ViewIssueTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in_as users(:ricardo)
    MetronImport.interactive_client = FakeMetron.new
  end

  teardown { MetronImport.interactive_client = nil }

  test "an owned issue shows its details and a remove button" do
    issue = issues(:paper_moons_1)
    get comic_path(issue)
    assert_response :success
    assert_select "title", "Paper Moons Vol. 2 #1 · Comic Stash"
    assert_select "h1", "Paper Moons Vol. 2 #1"
    assert_select "nav[aria-label=Breadcrumb] a[href=?]", comics_path(series: series(:paper_moons).id)
    assert_select "section[aria-label='Your copy']", /In your stash/
    assert_select "form[action=?] input[name=_method][value=patch]", comic_path(issue)
    assert_select "button", /Remove from collection/
  end

  test "creators and characters come from Metron's credits" do
    get comic_path(issues(:paper_moons_1))
    assert_select ".cs-credits dd", "Ines Varga"
    assert_select ".cs-credits", /Ines Varga and Kit Hale/
    assert_select "details.cs-disclosure dd", "June Park"
    assert_select ".cs-chips", /Juno Vale/
  end

  test "a missing issue offers Got it and the hunt list, and says where it fits" do
    get comic_path(issues(:paper_moons_3))
    assert_select "section[aria-label='Your copy']", /Fills the gap between #2 and #4/
    assert_select "button", /Got it/
    assert_select "button[data-controller=hunt-button][aria-pressed=true]"
  end

  test "previous and next link to the neighbouring issues in the series" do
    get comic_path(issues(:paper_moons_3))
    assert_select "nav[aria-label='Issues in this series'] a[rel=prev][href=?]", comic_path(issues(:paper_moons_2))
    assert_select "nav[aria-label='Issues in this series'] a[rel=next][href=?]", comic_path(issues(:paper_moons_4))
  end

  test "an issue without its details fetches them from Metron while the page loads" do
    issue = series(:night_signal).issues.create!(number: "2", metron_id: 9001)
    get comic_path(issue)
    assert_response :success
    assert_equal "The First Pane", issue.reload.title
    assert_select ".cs-credits dd", "Ines Varga"
  end

  test "an issue that already has its details doesn't call Metron" do
    get comic_path(issues(:paper_moons_1))
    assert_empty MetronImport.interactive_client.calls
  end

  test "when Metron fails, the issue page still loads with a message" do
    MetronImport.interactive_client = FakeMetron.new(error: Longbox::Metron::ServerError.new("down"))
    issue = series(:night_signal).issues.create!(number: "2", metron_id: 9001)
    get comic_path(issue)
    assert_response :success
    assert_select ".alert-info", /Metron didn't answer/
  end

  test "an unknown comic is a 404 page, not an error" do
    get comic_path(999_999)
    assert_response :not_found
  end

  test "Got it comes back to the issue with a message" do
    issue = issues(:paper_moons_3)
    patch comic_path(issue), params: { comic: { owned: "true" } }
    assert_redirected_to comic_path(issue)
    follow_redirect!
    assert_select ".alert", /Paper Moons Vol. 2 #3 is in your stash/
  end
  test "opening an issue twice calls Metron once, then again after an hour" do
    # NotFound leaves the issue still needing details, so a later view would try again.
    MetronImport.interactive_client = FakeMetron.new(error: Longbox::Metron::NotFound.new("gone"))
    issue = series(:night_signal).issues.create!(number: "2", metron_id: 9001)

    2.times { get comic_path(issue) }
    assert_equal [ [ :issue, 9001 ] ], MetronImport.interactive_client.calls

    travel 61.minutes do
      get comic_path(issue)
    end
    assert_equal 2, MetronImport.interactive_client.calls.size
  end
end
