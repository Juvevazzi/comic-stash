# One user's stash, seen against the shared catalogue.
class Stash
  STATUSES = %w[owned missing hunting].freeze

  Stats = Data.define(:series_count, :complete_runs, :comic_count, :added_this_month,
                      :streak, :streak_series, :missing_count, :series_with_gaps, :hunting_count)
  ClosestRun = Data.define(:series, :run)
  GapGroup = Data.define(:series, :issues)

  attr_reader :user, :today

  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  # Every series with at least one issue in the stash.
  def series
    Series.from(series_with_counts, :series)
  end

  # Every issue of the series that's out, or already in the stash.
  def issues
    released_or_mine = issues_with_status
      .where("COALESCE(issues.store_date, issues.cover_date) <= ? OR mine.id IS NOT NULL", today)
    Issue.from(released_or_mine, :issues)
  end

  # Released issues not owned, hunted or not. What Find the gaps lists.
  def missing_issues
    issues.where("stash_status <> 'owned'").merge(Issue.released(today))
  end

  # Issues of the series not owned yet that came out in the last month.
  def releases(limit: 3)
    window = issues_with_status
      .where("COALESCE(issues.store_date, issues.cover_date) BETWEEN ? AND ?", today - 1.month, today + 2.months)
      .where("mine.status IS DISTINCT FROM ?", CollectionItem.statuses[:owned])
    Issue.from(window, :issues).includes(:series)
         .order(Arel.sql("COALESCE(store_date, cover_date) DESC"), :id).limit(limit)
  end

  # A Longbox::Run for every series collected, keyed by series.
  def runs
    @runs ||= begin
      collected = user.collected_series.with_cover.to_a
      released = numbers_by_series(Issue.visible_to(user).released(today).where(series: collected))
      owned = numbers_by_series(user.owned_issues)
      collected.index_with do |series|
        Longbox::Run.new(released: released.fetch(series.id, []), owned: owned.fetch(series.id, []))
      end
    end
  end

  # The runs closest to finishing, picked by Longbox::Run.closest.
  def closest_runs(limit: 3)
    Longbox::Run.closest(runs.values, limit: limit).map do |run|
      ClosestRun.new(series: runs.key(run), run: run)
    end
  end

  # The headline numbers for the dashboard and profile.
  def stats
    @stats ||= begin
      streak_series, streak_run = runs.max_by { |_series, run| run.streak }
      Stats.new(
        series_count: runs.size,
        complete_runs: runs.values.count(&:complete?),
        comic_count: user.owned_issues.count,
        added_this_month: user.collection_items.owned.where(created_at: today.beginning_of_month..).count,
        streak: streak_run&.streak.to_i,
        streak_series: streak_series,
        missing_count: runs.values.sum(&:missing_count),
        series_with_gaps: runs.values.count { |run| run.missing_count.positive? },
        hunting_count: user.collection_items.hunting.count
      )
    end
  end

  # Find the gaps: one group per series with missing issues, each group's issues in number order. Two queries.
  def gap_groups
    missing = missing_issues.order(:sort_number, :number).to_a
    counted = series.where(id: missing.map(&:series_id).uniq).index_by(&:id)
    missing.group_by(&:series_id).map do |series_id, issues|
      GapGroup.new(series: counted.fetch(series_id), issues: issues)
    end
  end

  private

  def series_with_counts
    Series.where(id: user.issues.select(:series_id))
          .joins("LEFT JOIN publishers ON publishers.id = series.publisher_id")
          .select("series.*", "publishers.name AS publisher_name", Series::COVER_SELECT, sql(<<~SQL))
            (SELECT COUNT(*) FROM issues i
              WHERE i.series_id = series.id AND (i.added_by_id IS NULL OR i.added_by_id = :user) AND COALESCE(i.store_date, i.cover_date) <= :today) AS released_count,
            (SELECT COUNT(*) FROM issues i
              WHERE i.series_id = series.id AND (i.added_by_id IS NULL OR i.added_by_id = :user) AND COALESCE(i.store_date, i.cover_date) <= :today
                AND NOT EXISTS (SELECT 1 FROM collection_items ci
                                 WHERE ci.issue_id = i.id AND ci.user_id = :user AND ci.status = :owned)) AS missing_count,
            (SELECT COUNT(*) FROM collection_items ci JOIN issues i ON i.id = ci.issue_id
              WHERE i.series_id = series.id AND ci.user_id = :user AND ci.status = :hunting) AS hunting_count,
            (SELECT MAX(ci.created_at) FROM collection_items ci JOIN issues i ON i.id = ci.issue_id
              WHERE i.series_id = series.id AND ci.user_id = :user) AS added_at
          SQL
  end

  # Issue rows with the stash status, for the series in the stash. One query.
  def issues_with_status
    Issue.joins(:series)
         .joins("LEFT JOIN publishers ON publishers.id = series.publisher_id")
         .joins(sql("LEFT JOIN collection_items mine ON mine.issue_id = issues.id AND mine.user_id = :user"))
         .where(series_id: user.issues.select(:series_id))
         .where(sql("issues.added_by_id IS NULL OR issues.added_by_id = :user"))
         .select("issues.*", "series.name AS series_name", "series.sort_name AS series_sort_name",
                 "publishers.name AS publisher_name", "mine.created_at AS added_at",
                 sql("CASE mine.status WHEN :owned THEN 'owned' WHEN :hunting THEN 'hunting' ELSE 'missing' END AS stash_status"))
  end

  # Fills in :today, :user, :owned and :hunting, quoted.
  def sql(fragment)
    ActiveRecord::Base.sanitize_sql_array([ fragment, { today: today, user: user.id,
                                                        owned: CollectionItem.statuses[:owned],
                                                        hunting: CollectionItem.statuses[:hunting] } ])
  end

  def numbers_by_series(issues)
    issues.pluck(:series_id, :number).group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
  end
end
