class LeaveBalance < ApplicationRecord
  belongs_to :member
  belongs_to :leave_category
  
  # EH validations (simplified - EH also has leave_balance_adjustments)
  validates :member, :leave_category, :unit_type, presence: true
  validates :member_id, uniqueness: { scope: :leave_category_id }
end