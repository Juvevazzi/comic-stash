# Filters, sorts and pages a database query from the URL's query string
module TableQuery
  extend ActiveSupport::Concern

  def self.contains(value) = "%#{ActiveRecord::Base.sanitize_sql_like(value.strip)}%"

  private

  # Sets @filters, @sort, @direction, @total and @page for the view.
  def table_query(rows, filters:, sorts:, default_sort:, then_by:, per_page:)
    @filters = params.permit(*filters.keys).to_h.compact_blank.symbolize_keys
    @sort = sorts.key?(params[:sort]) ? params[:sort] : default_sort
    @direction = params[:direction] == "desc" ? "desc" : "asc"
    @total = rows.count

    shown = @filters.reduce(rows) { |query, (key, value)| filters.fetch(key).call(query, value) }
    column = Arel.sql(sorts.fetch(@sort))
    shown = shown.order(@direction == "desc" ? column.desc : column.asc, Arel.sql(then_by))
    @page = Page.new(shown, page: params[:page], per: per_page)
  end
end
