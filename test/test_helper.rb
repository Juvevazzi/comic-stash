ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/fake_metron"
require_relative "test_helpers/session_test_helper"
require_relative "test_helpers/stash_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # add_series, for tests that need a bigger stash than the fixtures.
    include StashTestHelper

    # No test ever talks to the real Metron. Opening an issue page now fetches
    # its details, so every test gets the fake by default; a test that needs a
    # failing Metron sets its own FakeMetron in its setup, which runs after this.
    setup do
      MetronImport.client = FakeMetron.new
      MetronImport.interactive_client = FakeMetron.new
    end

    teardown do
      MetronImport.client = nil
      MetronImport.interactive_client = nil
    end
  end
end
