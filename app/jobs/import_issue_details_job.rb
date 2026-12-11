# Fetches one issue's credits, characters, description and price from Metron in the background.
class ImportIssueDetailsJob < ApplicationJob
  queue_as :default
  retry_on Longbox::Metron::RateLimited, wait: 1.minute, attempts: 5
  retry_on Longbox::Metron::ServerError, wait: :polynomially_longer, attempts: 5
  discard_on Longbox::Metron::NotFound
  discard_on ActiveJob::DeserializationError

  def perform(issue)
    MetronImport.new.import_issue_details(issue)
  end
end
