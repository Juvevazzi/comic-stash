# Import from Metron. new searches Metron for a series while you wait (one
# request); create imports the series while you wait, a few seconds.
class ImportsController < ApplicationController
  rate_limit to: 10, within: 1.minute, only: :new, by: -> { Current.user.id },
           with: -> { redirect_to new_import_path, alert: "Too many searches. Wait a minute and try again." }
  rate_limit to: 5, within: 1.hour, only: :create, by: -> { Current.user.id },
            with: -> { redirect_to new_import_path(q: params[:q]), alert: "You've imported 5 series this hour. Try again later." }
  def new
    @q = params[:q].to_s.strip
    @results = []
    return if @q.empty?

    @results = MetronImport.client.search_series(@q).first(10)
    # A lookup by Metron id, so the view can link to each imported series.
    @imported = Series.where(metron_id: @results.pluck("id")).index_by(&:metron_id)
  rescue Longbox::Metron::Error
    @results = []
    # Shown by imports/_results inside the frame, so it appears in the dialog too
    @error = "Metron isn't answering right now. Try again in a minute."
  end

  def create
    metron_id = params.expect(:metron_id).to_i

    # Already in the catalogue: skip the import and go straight to ticking
    if (existing = Series.find_by(metron_id: metron_id))
      return redirect_to series_pick_path(existing),
                         notice: "#{existing.display_name} is already in the catalogue. Tick the issues you own."
    end

    series = MetronImport.new.import_series(metron_id)
    redirect_to series_pick_path(series),
                notice: "Imported #{series.display_name}: #{series.issues.where(added_by_id: nil).count} issues. Tick the ones you own."
  rescue Longbox::Metron::RateLimited
    redirect_to new_import_path(q: params[:q]), alert: "Metron is busy right now. Try again in a minute."
  rescue Longbox::Metron::NotFound
    redirect_to new_import_path(q: params[:q]), alert: "Metron doesn't have that series any more."
  rescue Longbox::Metron::Error, ActiveRecord::RecordInvalid => error
    Rails.logger.warn("[metron] import #{metron_id} failed: #{error.class}: #{error.message}")
    redirect_to new_import_path(q: params[:q]), alert: "That import didn't work. Try again in a minute."
  end
end
