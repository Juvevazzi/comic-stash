require "test_helper"
require "csv"

# Tests one stash never leaks into another.
class StashPrivacyTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:ada) }

  test "Find the gaps shows Ada's gaps, not Ricardo's hunt list" do
    get gaps_path
    assert_select "table.cs-gap-table tbody tr", 3

    get gaps_path(hunt: "1")
    assert_select "table.cs-gap-table tbody tr", 0
  end

  test "View issue shows Ada's copy, not Ricardo's" do
    get comic_path(issues(:paper_moons_3))
    assert_select ".cs-your-copy", /Missing from your stash/
    assert_select ".cs-your-copy button[aria-pressed=true]", 0
  end

  test "the CSV export has only Ada's statuses" do
    get profile_export_path(format: :csv)
    statuses = CSV.parse(response.body, headers: true).map { |row| row["Status"] }
    assert_equal %w[owned missing missing missing], statuses
  end

  test "Remove, Undo and taking off the hunt list never touch Ricardo's rows" do
    assert_no_difference -> { users(:ricardo).collection_items.count } do
      patch comic_path(issues(:paper_moons_2)), params: { comic: { owned: "false" } }
      delete comic_path(issues(:paper_moons_4))
      delete comic_hunt_path(issues(:paper_moons_3))
    end
  end

  test "Got it on an issue Ricardo is hunting gives Ada her own copy" do
    patch comic_path(issues(:paper_moons_3)), params: { comic: { owned: "true" } }
    assert users(:ada).owned_issues.include?(issues(:paper_moons_3))
    assert collection_items(:ricardo_paper_moons_3).reload.hunting?
  end
end
