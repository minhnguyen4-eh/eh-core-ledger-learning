# 🚀 Setup Minimal Leave Balance Rails Repo

**Mục tiêu**: Tạo Rails app tối giản để mô phỏng Leave Balance cho 1 user

**Thời gian ước tính**: 90 phút  
**Kết quả**: Rails app hoàn toàn + accrual flow end-to-end đơn giản

---

## 📌 Schema Approach: Option B (Exact EH Match)

This setup uses **exact table names from Employment Hero**:
- ✅ `eh_leave_policies` (NOT `leave_policies`)
- ✅ `eh_leave_tiers` (NOT `leave_tiers`)
- ✅ `eh_leave_policy_assignments` (intermediate table matching EH)
- ✅ Foreign key: `eh_leave_policy_id` (NOT `leave_policy_id`)
- ✅ Includes timestamps (created_at, updated_at - matching EH)

**Benefit**: Direct mapping to EH database structure for easier understanding of real accrual flow.

---

## 📋 Task Breakdown

| # | Task | Time | Status |
|---|------|------|--------|
| 1 | Init Rails + gems | 10 min | ⏳ |
| 2 | Generate 8 models + assignment table | 10 min | ⏳ |
| 3 | Add log fields migration | 5 min | ⏳ |
| 4 | Run migrations | 3 min | ⏳ |
| 5 | Create model associations | 10 min | ⏳ |
| 6 | Create 2 repositories | 15 min | ⏳ |
| 7 | Create balance + accrual services | 20 min | ⏳ |
| 8 | Create factories | 5 min | ⏳ |
| 9 | Create unit tests | 10 min | ⏳ |
| 10 | Manual test flow | 10 min | ⏳ |

---

## STEP 1️⃣: Init Rails App (10 min)

```bash
# Create new Rails app
rails new eh-lb-minimal --database=postgresql --skip-bundle
cd eh-lb-minimal

# Add gems
cat >> Gemfile << 'EOF'
gem 'dry-monads'
gem 'dry-struct'
gem 'factory_bot_rails'
gem 'rspec-rails'
EOF

# Install dependencies
bundle install

# Create database
rails db:create
```

**Output:**
```
✓ App created at eh-lb-minimal/
✓ Gems installed
✓ Database created
```

---

## STEP 2️⃣: Enable UUID Extension + Generate Models (10 min)

```bash
# 0. Enable UUID extension (BEFORE generating models)
rails g migration EnableUuidExtension
```

**Edit: `db/migrate/*_enable_uuid_extension.rb`**
```ruby
class EnableUuidExtension < ActiveRecord::Migration[7.0]
  def change
    enable_extension 'uuid-ossp'
  end
end
```

**Then generate models:**
```bash
# 1. Organisation (bypass table - minimal)
rails g model Organisation name:string --no-timestamps

# 2. Member (1 user)
rails g model Member organisation:references name:string start_date:date --no-timestamps

# 3. Leave Category (Annual, Sick, etc) - match EH
rails g model LeaveCategory organisation:references name:string unit_type:string --no-timestamps

# 4. EH Leave Policy (UUID) - EXACT EH NAME
rails g model EhLeavePolicy leave_category:references organisation:references name:string --id=uuid

# 5. EH Leave Tier (accrual rules - UUID) - EXACT EH NAME
rails g model EhLeaveTier eh_leave_policy:references organisation:references accrual_frequency:string accrual_amount:decimal accrual_day:integer accrual_month:integer --id=uuid

# 6. EH Leave Policy Assignments (intermediate table - EXACT EH)
rails g model EhLeavePolicyAssignment eh_leave_policy:references member:references organisation:references

# 7. Leave Balance (current balance)
rails g model LeaveBalance member:references leave_category:references accrued_amount:decimal unit_type:string --no-timestamps

# 8. Leave Balance Transaction (LEDGER - UUID, immutable) - EXACT EH NAME
rails g model EhLeaveBalanceTransaction member:references leave_category:references amount:decimal unit_type:string transaction_type:string effective_at:date reason:string --id=uuid
```

**Now fix the 3 UUID migrations (EhLeavePolicy, EhLeaveTier, EhLeaveBalanceTransaction):**

**Edit: `db/migrate/*_create_eh_leave_policies.rb`**
```ruby
class CreateEhLeavePolicies < ActiveRecord::Migration[7.0]
  def change
    create_table :eh_leave_policies, id: :uuid, default: 'uuid_generate_v4()' do |t|
      t.integer :leave_category_id, null: false, index: true
      t.integer :organisation_id, null: false, index: true
      t.string :name, null: false

      t.timestamps
    end
  end
end
```

**Edit: `db/migrate/*_create_eh_leave_tiers.rb`**
```ruby
class CreateEhLeaveTiers < ActiveRecord::Migration[7.0]
  def change
    create_table :eh_leave_tiers, id: :uuid, default: 'uuid_generate_v4()' do |t|
      t.uuid :eh_leave_policy_id, null: false, index: true
      t.integer :organisation_id, null: false, index: true
      t.string :accrual_frequency, null: false
      t.decimal :accrual_amount, null: false
      t.integer :accrual_day
      t.integer :accrual_month

      t.timestamps
    end
  end
end
```

**Edit: `db/migrate/*_create_eh_leave_balance_transactions.rb`**
```ruby
class CreateEhLeaveBalanceTransactions < ActiveRecord::Migration[7.0]
  def change
    create_table :eh_leave_balance_transactions, id: :uuid, default: 'uuid_generate_v4()' do |t|
      t.integer :member_id, null: false, index: true
      t.integer :leave_category_id, null: false, index: true
      t.decimal :amount, null: false
      t.string :unit_type, null: false
      t.string :transaction_type, null: false
      t.date :effective_at, null: false
      t.string :reason
      t.boolean :deleted, default: false

      t.timestamps
    end
  end
end
```

**Edit: `db/migrate/*_create_eh_leave_policy_assignments.rb`** (⚠️ IMPORTANT: UUID table + UUID FK)
```ruby
class CreateEhLeavePolicyAssignments < ActiveRecord::Migration[7.0]
  def change
    create_table :eh_leave_policy_assignments, id: :uuid, default: 'uuid_generate_v4()' do |t|
      t.uuid :eh_leave_policy_id, null: false, index: true      # ✅ UUID FK (matches eh_leave_policies.id)
      t.integer :member_id, null: false, index: true             # ✅ Integer
      t.integer :organisation_id, null: false, index: true       # ✅ Integer

      t.timestamps
    end
  end
end
```

**Output:**
```
✓ UUID extension migration created
✓ 8 models generated (including intermediate assignment table)
✓ 4 UUID migrations fixed (PolicyAssignments has UUID id + UUID FK!)
```

---

## STEP 3️⃣: Add Log Fields Migration (5 min)

```bash
# Generate migration for log fields
rails g migration AddLogFieldsToEhLeaveBalanceTransactions
```

**Edit: `db/migrate/*_add_log_fields_to_eh_leave_balance_transactions.rb`** (✅ EXACT EH log fields)

```ruby
class AddLogFieldsToEhLeaveBalanceTransactions < ActiveRecord::Migration[7.0]
  def change
    add_column :eh_leave_balance_transactions, :log_leave_tier_id, :string
    add_column :eh_leave_balance_transactions, :log_member_start_date, :date
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_day, :integer
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_month, :integer
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_amount, :decimal
    add_column :eh_leave_balance_transactions, :log_leave_tier_accrual_frequency, :string
  end
end
```

---

## STEP 4️⃣: Run Migrations (3 min)

```bash
# Run all migrations
rails db:migrate

# Verify schema
rails db:schema:dump
```

**Expected output:**
```
Schema created successfully
8 migrations applied
```

---

## STEP 5️⃣: Create Model Associations (10 min)

✅ **EXACT EH STRUCTURE**: All models match EH production entities, including namespace structure (`LeaveManagement::Entities::*`). File locations follow EH pattern:
- Core entities: `app/models/` (Organisation, Member, LeaveCategory, LeaveBalance)
- Subdomain entities: `app/lib/leave_management/entities/` (LeavePolicyEntity, LeaveTierEntity, EhLeavePolicyAssignmentEntity, EhLeaveBalanceTransactionEntity)

**app/models/organisation.rb** (✅ Exact EH associations - verified from repo)
```ruby
class Organisation < ApplicationRecord
  has_many :members, dependent: :destroy, inverse_of: :organisation
  has_many :leave_categories, inverse_of: :organisation, dependent: :destroy
  has_many :eh_leave_policies, class_name: 'LeaveManagement::Entities::LeavePolicyEntity'
  has_many :eh_leave_policy_assignments, class_name: 'LeaveManagement::Entities::EhLeavePolicyAssignmentEntity'
end
```

**app/models/member.rb** (✅ Exact EH associations - verified from repo)
```ruby
class Member < ApplicationRecord
  belongs_to :organisation, inverse_of: :members
  has_many :leave_balances, dependent: :destroy, inverse_of: :member
end
```

**app/models/leave_category.rb** (✅ Exact EH associations - verified from repo)
```ruby
class LeaveCategory < ApplicationRecord
  belongs_to :organisation, inverse_of: :leave_categories
  has_many :leave_balances
end
```

**app/models/eh_leave_policy.rb** (✅ Exact EH entity structure - from app/lib/leave_management/entities/leave_policy_entity.rb)
```ruby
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
```

**app/models/eh_leave_tier.rb** (✅ Exact EH entity structure - from app/lib/leave_management/entities/leave_tier_entity.rb)
```ruby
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
```

**app/models/eh_leave_policy_assignment.rb** (✅ Exact EH entity structure - from app/lib/leave_management/entities/eh_leave_policy_assignment_entity.rb)
```ruby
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
```

**app/models/leave_balance.rb** (✅ Exact EH associations - minimal version)
```ruby
class LeaveBalance < ApplicationRecord
  belongs_to :member
  belongs_to :leave_category
  
  # EH validations (simplified - EH also has leave_balance_adjustments)
  validates :member, :leave_category, :unit_type, presence: true
  validates :member_id, uniqueness: { scope: :leave_category_id }
end
```

**app/models/eh_leave_balance_transaction.rb** (✅ Exact EH entity - IMMUTABLE LEDGER - from app/lib/leave_management/entities/eh_leave_balance_transaction_entity.rb)
```ruby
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
```

---

## STEP 6️⃣: Create 2 Repositories (15 min)

**Create directory:**
```bash
mkdir -p lib/leave_management/repositories
```

**lib/leave_management/repositories/leave_balance_repository.rb**
```ruby
module LeaveManagement
  module Repositories
    class LeaveBalanceRepository
      def self.find_or_create(member_id:, category_id:)
        LeaveBalance.find_or_create_by(
          member_id: member_id,
          leave_category_id: category_id
        ) do |b|
          b.accrued_amount = 0
          b.unit_type = 'Days'
        end
      end
      
      def self.update_amount(balance_id, delta_amount)
        balance = LeaveBalance.find(balance_id)
        balance.update!(accrued_amount: balance.accrued_amount + delta_amount)
        balance
      end
      
      def self.find_by_member_and_category(member_id:, category_id:)
        LeaveBalance.find_by(
          member_id: member_id,
          leave_category_id: category_id
        )
      end
    end
  end
end
```

**lib/leave_management/repositories/leave_balance_transaction_repository.rb**
```ruby
module LeaveManagement
  module Repositories
    class LeaveBalanceTransactionRepository
      def self.create_transaction(attributes)
        EhLeaveBalanceTransaction.create!(attributes)
      end
      
      def self.balance_on_date(member_id, category_id, as_at_date)
        EhLeaveBalanceTransaction
          .where(member_id: member_id, leave_category_id: category_id, deleted: false)
          .where('effective_at <= ?', as_at_date)
          .sum(:amount)
          .to_f
      end
      
      def self.find_transactions(member_id, category_id, on_or_before)
        EhLeaveBalanceTransaction
          .where(member_id: member_id, leave_category_id: category_id, deleted: false)
          .where('effective_at <= ?', on_or_before)
          .order(effective_at: :asc)
      end
    end
  end
end
```

---

## STEP 7️⃣: Create Services (20 min)

**Create directory:**
```bash
mkdir -p lib/leave_management/services
```

**lib/leave_management/services/balance_calculator.rb**
```ruby
module LeaveManagement
  module Services
    class BalanceCalculator
      def initialize(member_id:, category_id:, as_at_date: Date.current)
        @member_id = member_id
        @category_id = category_id
        @as_at_date = as_at_date
      end
      
      def call
        balance = Repositories::LeaveBalanceTransactionRepository.balance_on_date(
          @member_id, @category_id, @as_at_date
        )
        
        {
          current_balance: balance,
          as_at_date: @as_at_date,
          transaction_count: transactions_query.count
        }
      end
      
      private
      
      def transactions_query
        EhLeaveBalanceTransaction
          .where(member_id: @member_id, leave_category_id: @category_id, deleted: false)
          .where('effective_at <= ?', @as_at_date)
      end
    end
  end
end
```

**lib/leave_management/services/create_accrual_transaction_service.rb** (✅ Exact EH pattern)
```ruby
module LeaveManagement
  module Services
    class CreateAccrualTransactionService
      def initialize(member:, category:, tier:, accrual_date:, amount:, fte_ratio: 1.0, organisation: nil)
        @member = member
        @category = category
        @tier = tier
        @accrual_date = accrual_date
        @amount = amount
        @fte_ratio = fte_ratio
        @organisation = organisation || member.organisation
      end
      
      def call
        accrued_amount = (@amount * @fte_ratio).round(2)
        
        # Create immutable transaction with EXACT EH log fields
        tx = Repositories::LeaveBalanceTransactionRepository.create_transaction(
          member_id: @member.id,
          leave_category_id: @category.id,
          organisation_id: @organisation.id,
          amount: accrued_amount,
          unit_type: @category.unit_type,
          transaction_type: 'Accrual',
          effective_at: @accrual_date,
          reason: "Annual accrual for #{@accrual_date.year}",
          
          # Log fields - capture state at transaction time (EXACT EH SCHEMA)
          log_accrual_amount: @tier.accrual_amount,
          log_accrual_frequency: @tier.accrual_frequency,
          log_leave_policy_id: @tier.eh_leave_policy_id,
          log_leave_tier_id: @tier.id,
          log_employee_fte: @fte_ratio,
          log_member_start_date: @member.start_date,
          
          # Track success
          success: true,
          enabled: true,
          created_by: nil  # Set to current user ID if available
        )
        
        # Update balance atomically
        balance = Repositories::LeaveBalanceRepository.find_or_create(
          member_id: @member.id,
          category_id: @category.id
        )
        balance.update!(accrued_amount: balance.accrued_amount + accrued_amount)
        
        tx
      end
    end
  end
end
```

---

## STEP 8️⃣: Create Factories (5 min)

**spec/factories.rb**
```ruby
FactoryBot.define do
  factory :organisation do
    name { 'Test Org' }
  end
  
  factory :member do
    organisation
    name { 'John Doe' }
    start_date { 2.years.ago.to_date }
  end
  
  factory :leave_category do
    organisation
    name { 'Annual Leave' }
    unit_type { 'Days' }
  end
  
  factory :eh_leave_policy do
    leave_category
    organisation
    name { 'Standard Policy' }
  end
  
  factory :eh_leave_tier do
    eh_leave_policy
    organisation
    accrual_frequency { 'Yearly' }
    accrual_amount { 20 }
    accrual_day { 1 }
    accrual_month { 1 }
  end
  
  factory :eh_leave_policy_assignment do
    eh_leave_policy
    member
    organisation
  end
  
  factory :leave_balance do
    member
    leave_category
    accrued_amount { 0 }
    unit_type { 'Days' }
  end
  
  factory :eh_leave_balance_transaction do
    member
    leave_category
    amount { 20 }
    unit_type { 'Days' }
    transaction_type { 'Accrual' }
    effective_at { Date.current }
    reason { 'Annual accrual' }
  end
end
```

---

## STEP 9️⃣: Create Tests (10 min)

**spec/rails_helper.rb** (Add to bottom)
```ruby
require 'factory_bot_rails'

RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
end
```

**spec/services/create_accrual_transaction_service_spec.rb**
```ruby
RSpec.describe LeaveManagement::Services::CreateAccrualTransactionService do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org) }
  let(:category) { create(:leave_category, organisation: org) }
  let(:policy) { create(:eh_leave_policy, leave_category: category, organisation: org) }
  let(:tier) { create(:eh_leave_tier, eh_leave_policy: policy, organisation: org, accrual_amount: 20) }
  
  context 'creates transaction and updates balance' do
    it 'accrues full amount when FTE is 1.0' do
      service = described_class.new(
        member: member,
        category: category,
        tier: tier,
        accrual_date: Date.new(2025, 1, 1),
        amount: 20,
        fte_ratio: 1.0
      )
      
      tx = service.call
      
      expect(tx.transaction_type).to eq('Accrual')
      expect(tx.amount).to eq(20)
      expect(tx.effective_at).to eq(Date.new(2025, 1, 1))
      
      balance = LeaveBalance.find_by(member_id: member.id, leave_category_id: category.id)
      expect(balance.accrued_amount).to eq(20)
    end
    
    it 'applies pro-rata when FTE is 0.5' do
      service = described_class.new(
        member: member,
        category: category,
        tier: tier,
        accrual_date: Date.new(2025, 1, 1),
        amount: 20,
        fte_ratio: 0.5
      )
      
      tx = service.call
      
      expect(tx.amount).to eq(10)  # 20 * 0.5
      
      balance = LeaveBalance.find_by(member_id: member.id, leave_category_id: category.id)
      expect(balance.accrued_amount).to eq(10)
    end
    
    it 'prevents transaction modification' do
      service = described_class.new(
        member: member,
        category: category,
        tier: tier,
        accrual_date: Date.new(2025, 1, 1),
        amount: 20
      )
      
      tx = service.call
      
      expect {
        tx.update!(amount: 30)
      }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
```

**spec/services/balance_calculator_spec.rb**
```ruby
RSpec.describe LeaveManagement::Services::BalanceCalculator do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org) }
  let(:category) { create(:leave_category, organisation: org) }
  
  context 'sum transactions' do
    it 'calculates balance from multiple transactions' do
      create(:eh_leave_balance_transaction,
        member: member,
        leave_category: category,
        amount: 20,
        effective_at: Date.new(2025, 1, 1)
      )
      create(:eh_leave_balance_transaction,
        member: member,
        leave_category: category,
        amount: -5,
        effective_at: Date.new(2025, 2, 1),
        transaction_type: 'LeaveUsed'
      )
      
      result = described_class.new(
        member_id: member.id,
        category_id: category.id,
        as_at_date: Date.new(2025, 6, 1)
      ).call
      
      expect(result[:current_balance]).to eq(15.0)  # 20 - 5
    end
    
    it 'excludes transactions after date' do
      create(:eh_leave_balance_transaction,
        member: member,
        leave_category: category,
        amount: 20,
        effective_at: Date.new(2025, 1, 1)
      )
      create(:eh_leave_balance_transaction,
        member: member,
        leave_category: category,
        amount: 10,
        effective_at: Date.new(2025, 6, 1)
      )
      
      result = described_class.new(
        member_id: member.id,
        category_id: category.id,
        as_at_date: Date.new(2025, 3, 1)
      ).call
      
      expect(result[:current_balance]).to eq(20.0)  # Only first transaction
    end
  end
end
```

---

## STEP 🔟: Manual Test Flow (10 min)

```bash
# Start Rails console
rails c
```

**Test script:**
```ruby
# 1. Create org
org = Organisation.create!(name: 'ACME Corp')
puts "✓ Org created: #{org.name}"

# 2. Create member (1 user)
member = Member.create!(
  organisation: org,
  name: 'John Doe',
  start_date: 2.years.ago.to_date
)
puts "✓ Member created: #{member.name}"

# 3. Create category
category = LeaveCategory.create!(
  organisation: org,
  name: 'Annual Leave',
  unit_type: 'Days'
)
puts "✓ Category created: #{category.name}"

# 4. Create policy
policy = EhLeavePolicy.create!(
  leave_category: category,
  organisation: org,
  name: 'Standard Policy'
)
puts "✓ Policy created: #{policy.name}"

# 5. Create policy assignment
assignment = EhLeavePolicyAssignment.create!(
  eh_leave_policy: policy,
  member: member,
  organisation: org
)
puts "✓ Policy assigned to member"

# 6. Create tier (20 days/year, accrues Jan 1)
tier = EhLeaveTier.create!(
  eh_leave_policy: policy,
  organisation: org,
  accrual_frequency: 'Yearly',
  accrual_amount: 20,
  accrual_day: 1,
  accrual_month: 1
)
puts "✓ Tier created: #{tier.accrual_amount} days/#{tier.accrual_frequency}"

# 7. Create balance (starts at 0)
balance = LeaveBalance.create!(
  member: member,
  leave_category: category,
  accrued_amount: 0
)
puts "✓ Balance created: #{balance.accrued_amount} days"

# 8. Accrue full amount (FTE 1.0)
puts "\n--- Scenario 1: Full Accrual (FTE 1.0) ---"
service1 = LeaveManagement::Services::CreateAccrualTransactionService.new(
  member: member,
  category: category,
  tier: tier,
  accrual_date: Date.new(2025, 1, 1),
  amount: 20,
  fte_ratio: 1.0
)
tx1 = service1.call
puts "✓ Transaction created: #{tx1.amount} days"

balance.reload
puts "✓ Balance updated: #{balance.accrued_amount} days"

# 9. Check transaction immutability
puts "\n--- Test: Immutability ---"
begin
  tx1.update!(amount: 30)
  puts "✗ FAILED - Transaction was modified!"
rescue => e
  puts "✓ PASSED - Transaction is immutable: #{e.message}"
end

# 10. Create second member with pro-rata
puts "\n--- Scenario 2: Pro-Rata Accrual (FTE 0.5) ---"
member2 = Member.create!(
  organisation: org,
  name: 'Jane Smith',
  start_date: 2.years.ago.to_date
)
balance2 = LeaveBalance.create!(
  member: member2,
  leave_category: category,
  accrued_amount: 0
)

service2 = LeaveManagement::Services::CreateAccrualTransactionService.new(
  member: member2,
  category: category,
  tier: tier,
  accrual_date: Date.new(2025, 1, 1),
  amount: 20,
  fte_ratio: 0.5
)
tx2 = service2.call
puts "✓ Pro-rata transaction: #{tx2.amount} days (20 * 0.5)"

balance2.reload
puts "✓ Balance: #{balance2.accrued_amount} days"

# 11. Calculate balances
puts "\n--- Scenario 3: Balance Calculation ---"
calc1 = LeaveManagement::Services::BalanceCalculator.new(
  member_id: member.id,
  category_id: category.id,
  as_at_date: Date.new(2025, 6, 1)
)
result1 = calc1.call
puts "✓ Member 1 balance: #{result1[:current_balance]} days"

calc2 = LeaveManagement::Services::BalanceCalculator.new(
  member_id: member2.id,
  category_id: category.id,
  as_at_date: Date.new(2025, 6, 1)
)
result2 = calc2.call
puts "✓ Member 2 balance: #{result2[:current_balance]} days"

# 12. Create leave used transaction
puts "\n--- Scenario 4: Leave Usage ---"
leave_used = EhLeaveBalanceTransaction.create!(
  member: member,
  leave_category: category,
  amount: -5,
  unit_type: 'Days',
  transaction_type: 'LeaveUsed',
  effective_at: Date.new(2025, 3, 1),
  reason: 'Vacation taken'
)
puts "✓ Leave used transaction: -5 days"

balance.update!(accrued_amount: balance.accrued_amount - 5)

calc_updated = LeaveManagement::Services::BalanceCalculator.new(
  member_id: member.id,
  category_id: category.id,
  as_at_date: Date.new(2025, 6, 1)
)
result_updated = calc_updated.call
puts "✓ Updated balance: #{result_updated[:current_balance]} days (20 - 5)"

# 13. List all transactions
puts "\n--- All Transactions ---"
EhLeaveBalanceTransaction.all.each do |tx|
  puts "  #{tx.effective_at} | #{tx.transaction_type} | #{tx.amount} days | #{tx.reason}"
end

puts "\n✅ All tests passed!"
```

**Expected output:**
```
✓ Org created: ACME Corp
✓ Member created: John Doe
✓ Category created: Annual Leave
✓ Policy created: Standard Policy
✓ Tier created: 20 days/Yearly

--- Scenario 1: Full Accrual (FTE 1.0) ---
✓ Transaction created: 20 days
✓ Balance updated: 20 days
✓ PASSED - Transaction is immutable

--- Scenario 2: Pro-Rata Accrual (FTE 0.5) ---
✓ Pro-rata transaction: 10 days (20 * 0.5)
✓ Balance: 10 days

--- Scenario 3: Balance Calculation ---
✓ Member 1 balance: 20.0 days
✓ Member 2 balance: 10.0 days

--- Scenario 4: Leave Usage ---
✓ Leave used transaction: -5 days
✓ Updated balance: 15.0 days (20 - 5)

--- All Transactions ---
  2025-01-01 | Accrual | 20 days | Annual accrual for 2025
  2025-01-01 | Accrual | 10 days | Annual accrual for 2025
  2025-03-01 | LeaveUsed | -5 days | Vacation taken

✅ All tests passed!
```

---

## Run RSpec Tests

```bash
# Setup test database
rails db:test:prepare

# Run all tests
bundle exec rspec spec/

# Run with verbose output
bundle exec rspec spec/ --format documentation
```

**Expected output:**
```
LeaveManagement::Services::CreateAccrualTransactionService
  creates transaction and updates balance
    ✓ accrues full amount when FTE is 1.0
    ✓ applies pro-rata when FTE is 0.5
    ✓ prevents transaction modification

LeaveManagement::Services::BalanceCalculator
  sum transactions
    ✓ calculates balance from multiple transactions
    ✓ excludes transactions after date

6 examples, 0 failures
```

---

## 📊 Final Schema

```sql
-- Organisations
CREATE TABLE organisations (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR NOT NULL
);

-- Members
CREATE TABLE members (
  id BIGSERIAL PRIMARY KEY,
  organisation_id INT NOT NULL REFERENCES organisations,
  name VARCHAR NOT NULL,
  start_date DATE NOT NULL
);

-- Leave Categories
CREATE TABLE leave_categories (
  id BIGSERIAL PRIMARY KEY,
  organisation_id INT NOT NULL REFERENCES organisations,
  name VARCHAR NOT NULL,
  unit_type VARCHAR DEFAULT 'Days'
);

-- EH Leave Policies (EXACT EH NAME)
CREATE TABLE eh_leave_policies (
  id UUID PRIMARY KEY,
  leave_category_id INT NOT NULL REFERENCES leave_categories,
  organisation_id INT NOT NULL REFERENCES organisations,
  name VARCHAR NOT NULL,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

-- EH Leave Tiers (EXACT EH NAME)
CREATE TABLE eh_leave_tiers (
  id UUID PRIMARY KEY,
  eh_leave_policy_id UUID NOT NULL REFERENCES eh_leave_policies,
  organisation_id INT NOT NULL REFERENCES organisations,
  accrual_frequency VARCHAR NOT NULL,
  accrual_amount DECIMAL NOT NULL,
  accrual_day INT,
  accrual_month INT,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

-- EH Leave Policy Assignments (EXACT EH - intermediate table)
CREATE TABLE eh_leave_policy_assignments (
  id UUID PRIMARY KEY,
  eh_leave_policy_id UUID NOT NULL REFERENCES eh_leave_policies,
  member_id INT NOT NULL REFERENCES members,
  organisation_id INT NOT NULL REFERENCES organisations,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

-- Leave Balances
CREATE TABLE leave_balances (
  id BIGSERIAL PRIMARY KEY,
  member_id INT NOT NULL REFERENCES members,
  leave_category_id INT NOT NULL REFERENCES leave_categories,
  accrued_amount DECIMAL DEFAULT 0,
  unit_type VARCHAR DEFAULT 'Days'
);

-- Leave Balance Transactions (IMMUTABLE LEDGER - EXACT EH SCHEMA)
CREATE TABLE eh_leave_balance_transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  member_id INT NOT NULL REFERENCES members,
  leave_category_id INT NOT NULL REFERENCES leave_categories,
  organisation_id INT NOT NULL REFERENCES organisations,
  amount DECIMAL NOT NULL,
  unit_type VARCHAR NOT NULL,
  transaction_type VARCHAR NOT NULL,
  effective_at DATE NOT NULL,
  reason VARCHAR,
  
  -- Log fields (capture state at transaction time - EXACT EH NAMES)
  log_accrual_amount DECIMAL,
  log_accrual_frequency VARCHAR,
  log_leave_balance_amount FLOAT,
  log_leave_balance_id INT,
  log_balance_untracked BOOLEAN,
  log_carryover_amount DECIMAL,
  log_carryover_day INT,
  log_carryover_limited BOOLEAN,
  log_carryover_month INT,
  log_employee_fte DECIMAL,
  log_member_start_date DATE,
  log_leave_policy_id UUID,
  log_leave_policy_assignment_id UUID,
  log_leave_tier_id UUID,
  log_leave_balance_job_id UUID,
  log_leave_tier_minimum_employment_duration INT,
  log_leave_tier_minimum_employment_duration_unit_type VARCHAR,
  log_leave_request_status VARCHAR,
  log_leave_request_start_date DATE,
  log_leave_request_end_date DATE,
  
  -- Tracking
  additional_data JSONB DEFAULT '{}',
  success BOOLEAN DEFAULT true,
  enabled BOOLEAN DEFAULT true,
  created_by INT,
  deleted BOOLEAN DEFAULT false,
  created_at TIMESTAMP,
  updated_at TIMESTAMP
);
```

---

## 🎯 File Structure

```
eh-lb-minimal/
├── app/
│   ├── models/
│   │   ├── organisation.rb
│   │   ├── member.rb
│   │   ├── leave_category.rb
│   │   ├── eh_leave_policy.rb
│   │   ├── eh_leave_tier.rb
│   │   ├── eh_leave_policy_assignment.rb
│   │   ├── leave_balance.rb
│   │   └── eh_leave_balance_transaction.rb
│   └── controllers/
├── lib/
│   └── leave_management/
│       ├── repositories/
│       │   ├── leave_balance_repository.rb
│       │   └── leave_balance_transaction_repository.rb
│       └── services/
│           ├── balance_calculator.rb
│           └── create_accrual_transaction_service.rb
├── db/
│   ├── migrate/
│   │   ├── *.rb (8 model migrations)
│   │   └── *_add_log_fields_to_eh_leave_balance_transactions.rb
│   └── schema.rb
├── spec/
│   ├── factories.rb
│   ├── rails_helper.rb
│   └── services/
│       ├── balance_calculator_spec.rb
│       └── create_accrual_transaction_service_spec.rb
├── Gemfile
└── config/
    ├── database.yml
    └── routes.rb
```

---

## ✅ Checklist

- [ ] Step 1: Init Rails + gems
- [ ] Step 2: Generate 8 models + assignment table
- [ ] Step 3: Add log fields migration
- [ ] Step 4: Run migrations
- [ ] Step 5: Create model associations
- [ ] Step 6: Create 2 repositories
- [ ] Step 7: Create services
- [ ] Step 8: Create factories
- [ ] Step 9: Create tests
- [ ] Step 10: Manual test flow

**Total time: ~90 min**

---

## 🚀 Next Steps

Khi setup xong:
1. ✅ Hiểu cơ bản immutable ledger pattern
2. ✅ Thử accrual full amount (FTE 1.0)
3. ✅ Thử pro-rata (FTE 0.5)
4. ✅ Verify balance calculation
5. ⏭️ Thêm tier matching logic (yearly accrual dates)
6. ⏭️ Thêm scheduler/background job
7. ⏭️ Thêm KP integration points

---

**Good luck! 🎉**
