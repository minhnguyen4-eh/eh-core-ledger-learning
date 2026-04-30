module LeaveManagement
  module Entities
    class EhLeavePolicyAssignmentEntity < ApplicationRecord
      include AuditHero::DSL::Auditable

      self.table_name = 'eh_leave_policy_assignments'

      belongs_to :member, class_name: '::Member'
      belongs_to :organisation, class_name: '::Organisation', foreign_key: :organisation_id
      belongs_to :eh_leave_policy,
                 class_name: '::LeaveManagement::Entities::LeavePolicyEntity',
                 foreign_key: :eh_leave_policy_id
      belongs_to :leave_category,
                 class_name: '::LeaveManagement::Entities::LeaveCategoryEntity'

      # Scopes for assignment queries
      scope :available, -> { where(deleted: false, enabled: true) }
      scope :of_organisation, ->(organisation_id) { where(organisation_id: organisation_id) }
      scope :of_member, ->(member_id) { where(member_id: member_id) }
      scope :of_leave_category, ->(leave_category_id) { where(leave_category_id: leave_category_id) }
      scope :of_eh_leave_policy, ->(eh_leave_policy_id) { where(eh_leave_policy_id: eh_leave_policy_id) }
    end
  end
end