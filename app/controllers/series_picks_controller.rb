# Tick your issues: straight after an import, every issue in the series as a
# tile. Ticked tiles become owned issues in your stash (CollectionItem).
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
    # Only issues of this series that you can see: ids from anywhere else are ignored
    issues = @series.issues.visible_to(Current.user).where(id: ids).to_a

    # All or nothing, like bulk add
    CollectionItem.transaction do
      issues.each { |issue| Current.user.collect!(issue) }
    end

    redirect_to comics_path(series: @series.id),
                notice: "Added #{helpers.pluralize(issues.size, "issue")} from #{@series.display_name} to your stash."
  end

  private

  # The catalogue plus your own hand-added series; anything else is a 404
  def set_series
    @series = Series.visible_to(Current.user).find(params[:series_id])
  end
end
