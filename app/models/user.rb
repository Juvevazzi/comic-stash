# has_secure_password (bcrypt) stores only a one-way hash of the password, and adds User.authenticate_by, the password_challenge check and password reset tokens.
class User < ApplicationRecord
  CURRENCIES = %w[EUR GBP USD CAD].freeze
  APPEARANCES = %w[light dark system].freeze

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :collection_items, dependent: :destroy
  has_many :issues, through: :collection_items

  normalizes :email_address, with: ->(email) { email.strip.downcase }
  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: { message: "Enter the name to show on your profile." }, length: { maximum: 80 }
  validates :email_address,
            format: { with: URI::MailTo::EMAIL_REGEXP, message: "Enter an email like name@example.com." },
            uniqueness: { message: "There's already an account with this email. Try logging in." }
  # allow_nil
  validates :password, allow_nil: true,
                       format: { with: /\A(?=.*\d).{8,72}\z/, message: "Use at least 8 characters, including a number." }
  # A box on the sign-up form when the account is made.
  validates :terms_accepted, acceptance: { allow_nil: false, message: "Agree to the Terms and Privacy policy to continue." },
                             on: :create
  validates :currency, inclusion: { in: CURRENCIES }
  validates :appearance, inclusion: { in: APPEARANCES }

  before_save :stamp_password_change, if: :will_save_change_to_password_digest?

  def initials
    name.split.first(2).map { |word| word[0] }.join.upcase
  end

  def first_name = name.split.first

  def member_since = created_at.to_date

  def owned_issues = issues.merge(CollectionItem.owned)

  def hunted_issues = issues.merge(CollectionItem.hunting)

  # The series you collect
  def collected_series = Series.where(id: issues.select(:series_id))

  # Add to collection (or change from hunting to owned). If already owned, does nothing.
  def collect!(issue)
    item = collection_items.find_or_initialize_by(issue: issue)
    item.update!(status: :owned)
    item
  end

  # Remove from collection
  def uncollect!(issue) = collection_items.where(issue: issue).destroy_all

  # Add to hunt list
  def hunt!(issue)
    collection_items.find_or_create_by!(issue: issue) { |item| item.status = :hunting }
  end

  # Take off the hunt list
  def unhunt!(issue) = collection_items.hunting.where(issue: issue).destroy_all

  # Run of one series worked out by the Longbox gem
  def run_for(series)
    Longbox::Run.new(released: series.issues.released.pluck(:number),
                     owned: owned_issues.where(series: series).pluck(:number))
  end

  private

  def stamp_password_change
    self.password_changed_at = Time.current
  end
end
