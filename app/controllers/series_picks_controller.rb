# Tick your issues: straight after an import, every issue in the series as a tile.
class SeriesPicksController < ApplicationController
  before_action :set_series

  # GET /series/:series_id/pick
  def show
    @issues = @series.issues.visible_to(Current.user).in_order
    @owned_ids = Current.user.owned_issues.where(series: @series).pluck(:id).to_set
  end

  # POST /series/:series_id/pick   (params: issue_ids[])
  def create
    ids = Array(params[:issue_ids]).map(&:to_i)
    issues = @series.issues.visible_to(Current.user).where(id: ids).to_a

    CollectionItem.transaction do
      issues.each { |issue| Current.user.collect!(issue) }
    end

    redirect_to comics_path(series: @series.id),
                notice: "Added #{helpers.pluralize(issues.size, "issue")} from #{@series.display_name} to your stash."
  end

  private

  def set_series
    @series = Series.visible_to(Current.user).find(params[:series_id])
  end
end
