class EhLeaveBalanceTransaction < ApplicationRecord
  belongs_to :member
  belongs_to :leave_category
end
