module DashboardHelper
  def release_note(issue)
    date = issue.released_on.strftime("%-d %b")
    issue.released? ? "Out #{date} · not in your stash yet" : "Out #{date}"
  end
end
