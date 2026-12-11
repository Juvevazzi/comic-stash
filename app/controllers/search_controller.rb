class SearchController < ApplicationController
  TABS = { "all" => "All", "series" => "Your series", "issues" => "Your issues",
           "catalogue" => "Not in your stash" }.freeze

  PREVIEW = { "series" => 3, "issues" => 6, "catalogue" => 4 }.freeze

  def index
    @search = StashSearch.new(Stash.new(Current.user), params[:q])
    @tab = TABS.key?(params[:tab]) ? params[:tab] : "all"
    @statuses = Array(params[:status]) & Stash::STATUSES

    @series = @search.series
    @all_issues = @search.issues
    @issues = @statuses.any? ? @search.issues(@statuses) : @all_issues
    @catalogue = @search.catalogue

    @counts = { "series" => @series.size, "issues" => @issues.size, "catalogue" => @catalogue.size }
    @counts["all"] = @counts.values.sum
  end
end
