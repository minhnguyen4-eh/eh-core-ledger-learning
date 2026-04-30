module LeaveManagement
  module Entities
    class LeaveTierEntity < ApplicationRecord
      include AuditHero::DSL::Auditable

      self.table_name = 'eh_leave_tiers'

      belongs_to :leave_policy, class_name: '::LeaveManagement::Entities::LeavePolicyEntity', 
                                 foreign_key: :eh_leave_policy_id
      has_many :leave_tier_band_entitlements, dependent: :destroy,
               class_name: '::LeaveTierBandEntitlement',
               foreign_key: :eh_leave_tier_id

      validates :accrual_amount, :accrual_frequency, :eh_leave_policy_id, presence: true
    end
  end
end