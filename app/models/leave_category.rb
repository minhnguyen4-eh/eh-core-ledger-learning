class LeaveCategory < ApplicationRecord
  belongs_to :organisation, inverse_of: :leave_categories
  has_many :leave_balances
end