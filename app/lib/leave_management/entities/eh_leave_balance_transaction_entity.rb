module LeaveManagement
  module Entities
    class EhLeaveBalanceTransactionEntity < ApplicationRecord
      include AuditHero::DSL::Auditable

      self.table_name = 'eh_leave_balance_transactions'

      belongs_to :resource, polymorphic: true
      belongs_to :member, class_name: '::Member'
      belongs_to :organisation, class_name: '::Organisation'
      belongs_to :leave_category, class_name: '::LeaveManagement::Entities::LeaveCategoryEntity'

      # Scopes for querying audit trail (exact EH scopes)
      scope :with_organisation, -> { joins(:organisation) }
      scope :with_member, -> { joins(:member) }
      scope :with_leave_category, -> { joins(:leave_category) }
      scope :recent, -> { order('eh_leave_balance_transactions.created_at DESC') }
      scope :created_since, ->(time) { where('eh_leave_balance_transactions.created_at >= ?', time) }
      scope :created_before, ->(time) { where('eh_leave_balance_transactions.created_at < ?', time) }
      scope :success, -> { where(success: true) }

      # Primary key is UUID - alias for partition key compatibility
      alias_method :uuid, :id
    end
  end
end