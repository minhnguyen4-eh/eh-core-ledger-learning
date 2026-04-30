class Organisation < ApplicationRecord
  has_many :members, dependent: :destroy, inverse_of: :organisation
  has_many :leave_categories, inverse_of: :organisation, dependent: :destroy
  has_many :eh_leave_policies, class_name: 'LeaveManagement::Entities::LeavePolicyEntity'
  has_many :eh_leave_policy_assignments, class_name: 'LeaveManagement::Entities::EhLeavePolicyAssignmentEntity'
end