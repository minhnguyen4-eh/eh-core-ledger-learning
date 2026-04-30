module LeaveManagement
  module Entities
    class LeavePolicyEntity < ApplicationRecord
      include AuditHero::DSL::Auditable

      self.table_name = 'eh_leave_policies'

      # Enums matching EH exactly
      enum :forfeiture_type, { no_forfeiture: 0, fixed_amount: 1, all_carryover: 2 }
      enum :accrual_limit_type, { not_limited: 0, limited: 1 }
      enum :accrual_timing, {
        start_of_period: 'start_of_period',
        end_of_period: 'end_of_period',
        start_of_next_period: 'start_of_next_period'
      }
      enum :unassignment_rule, {
        keep_current_entitlement: 'keep_current_entitlement',
        remove_current_entitlement: 'remove_current_entitlement',
        remove_remaining_balance: 'remove_remaining_balance',
        remove_prorated_entitlement: 'remove_prorated_entitlement'
      }, default: :keep_current_entitlement

      belongs_to :organisation, class_name: '::Organisation'
      belongs_to :leave_category, class_name: '::LeaveManagement::Entities::LeaveCategoryEntity'
      has_many :eh_leave_tiers, dependent: :destroy, foreign_key: :eh_leave_policy_id

      validates :name, :leave_category_id, :organisation_id, presence: true
    end
  end
end