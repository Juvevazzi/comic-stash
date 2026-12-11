# A comic publisher. Shared by every user; most come from Metron.
class Publisher < ApplicationRecord
  has_many :series, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: 120 }
  validates :metron_id, uniqueness: true, allow_nil: true
  def to_s = name
end
