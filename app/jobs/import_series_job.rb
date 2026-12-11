# Imports one series from Metron in the background.
class ImportSeriesJob < ApplicationJob
  queue_as :default

  # Metron allows 20 requests a minute
  retry_on Longbox::Metron::RateLimited, wait: 1.minute, attempts: 5
  retry_on Longbox::Metron::ServerError, wait: :polynomially_longer, attempts: 5
  discard_on Longbox::Metron::NotFound

  def perform(metron_id)
    MetronImport.new.import_series(metron_id)
  end
end
