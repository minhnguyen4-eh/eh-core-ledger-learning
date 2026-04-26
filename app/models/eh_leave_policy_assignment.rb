class EhLeavePolicyAssignment < ApplicationRecord
  belongs_to :eh_leave_policy
  belongs_to :member
  belongs_to :organisation
end
