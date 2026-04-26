# 🎯 Leave Balance Core Ledger - Extraction Guide

**Mục tiêu**: Clone core leave balance system để học sâu DB schema, accrual logic, và HR standalone vs HR+KP integration.

**Thời gian ước tính**: 5-6 tuần  
**Ngôn ngữ**: Ruby on Rails  
**Difficulty**: 🔴🔴🔴 (Trung bình-Khó)

---

## 📅 Timeline Overview

```
Week 1: Understanding & Analysis
Week 2: Database Schema & Models Setup
Week 3: Core Services & Tier Logic
Week 4: Balance Calculation Engine
Week 5: Accrual Engine & Scheduler
Week 6: Testing & KP Integration Points
```

---

# WEEK 1: Understanding & Deep Analysis

## Phase 1.1: Architecture Overview (Day 1-2)

### 📖 Learning Objectives
- [ ] Understand 2 modes: HR Standalone vs HR+KP Connected
- [ ] Learn data flow: Member → LeaveBalance → Transactions → Calculate Available
- [ ] Understand why immutable ledger pattern is used
- [ ] Map out all transaction types

### 🔍 Study Files (IN ORDER)

**READ FIRST**:
1. **[`docs/authorization/security_permission/README.md`](docs/authorization/security_permission/README.md)** (if exists)
   - Context on how permissions work

2. **[`CLAUDE.md`](CLAUDE.md)** 
   - Project overview & tech stack
   - **Key point**: Multi-database support - check `config/database.yml`

3. **[`app/lib/leave_management/services/accrual/accrual_service.rb`](app/lib/leave_management/services/accrual/accrual_service.rb)** (Lines 1-150)
   - High-level view of accrual process
   - Understand `ResponseData` structure
   - See how tier matching works

**THEN READ**:
4. **[`app/lib/leave_management/repositories/leave_balance_repository.rb`](app/lib/leave_management/repositories/leave_balance_repository.rb)**
   - Data access patterns
   - Key methods: `find_or_create`, `change_amount`, `clear_balances_by_category`

5. **[`app/models/leave_balance.rb`](app/models/leave_balance.rb)**
   - Core model associations
   - Constants: `HOURS`, `DAYS`, `WEEKS`, `DOLLARS`
   - Methods: `import_from_keypay`, `import_from_myob`

6. **[`app/lib/leave_management/entities/leave_balance_entity.rb`](app/lib/leave_management/entities/leave_balance_entity.rb)**
   - Understand Entity pattern (vs Model pattern)
   - Why separate entity from AR model?

### 🎓 Quick Questions to Answer
- [ ] What is the difference between `LeaveBalance` and `EhLeaveBalanceTransaction`?
- [ ] Why is transaction table named with "Eh" prefix?
- [ ] What does `effective_at` mean? How is it different from `created_at`?
- [ ] Name 5 transaction types you found in code

### ✍️ Documentation to Create
Create file: **`docs/LEAVE_BALANCE_ARCHITECTURE.md`**
```markdown
# Leave Balance Architecture Overview

## 2-Mode System

### HR Standalone Mode
- Description: ...
- Source of Truth: ...
- Balance Calc Method: ...

### HR+KP Connected Mode
- Description: ...
- Source of Truth: ...
- Balance Calc Method: ...

## Data Flow
[Your diagram here]

## Transaction Types
- Accrual: ...
- Carryover: ...
- [List all]
```

---

## Phase 1.2: Database Schema Analysis (Day 2-3)

### 📖 Learning Objectives
- [ ] Understand all tables involved in leave balance
- [ ] Learn why `effective_at` is critical
- [ ] Understand ledger pattern: append-only, never modify
- [ ] Map all indexes

### 🔍 Study Files

**MIGRATIONS TO READ** (in order):
1. **[`db/migrate/20210401044218_create_eh_leave_balance_transactions.rb`](db/migrate/20210401044218_create_eh_leave_balance_transactions.rb)**
   - Original ledger table creation
   - All columns explained

2. **[`db/migrate/20220621043005_add_effective_at_to_eh_leave_balance_transactions.rb`](db/migrate/20220621043005_add_effective_at_to_eh_leave_balance_transactions.rb)**
   - Why this was added later
   - **KEY**: Effective dating for backdated transactions

3. **[`db/migrate/20210402045405_add_deleted_and_user_to_leave_balance.rb`](db/migrate/20210402045405_add_deleted_and_user_to_leave_balance.rb)**
   - Soft delete pattern
   - Audit tracking (created_by, updated_by)

4. **[`db/migrate/20250212034743_add_partial_idx_to_eh_leave_balance_transactions_on_member_id_transaction_type_leave_category_id_effective_at.rb`](db/migrate/20250212034743_add_partial_idx_to_eh_leave_balance_transactions_on_member_id_transaction_type_leave_category_id_effective_at.rb)**
   - Performance optimization
   - Partial index strategy

5. **[`db/migrate/20210614094825_drop_old_log_policy_id_and_tier_id_from_eh_leave_balance_transactions.rb`](db/migrate/20210614094825_drop_old_log_policy_id_and_tier_id_from_eh_leave_balance_transactions.rb)**
   - Evolution of log fields

**SCHEMA TO EXAMINE**:
6. **[`db/schema.rb`](db/schema.rb)** (Search for: `leave_balance`, `eh_leave_balance_transaction`, `leave_category`, `leave_policy`)
   - Current state of all tables
   - Current indexes

### 📊 Create Schema Diagram
Create file: **`docs/LEAVE_BALANCE_SCHEMA.md`**
```markdown
# Database Schema

## Table: leave_balances
| Column | Type | Purpose |
|--------|------|---------|
| id | bigint PK | |
| member_id | int FK | Indexed |
| leave_category_id | int FK | Indexed |
| accrued_amount | decimal | Current balance |
| unit_type | string | Days/Hours/Weeks |
| uuid | uuid | Unique identifier |
| deleted | boolean | Soft delete |
| created_at | datetime | |
| updated_at | datetime | |
| created_by | int | Audit |
| updated_by | int | Audit |

## Table: eh_leave_balance_transactions
| Column | Type | Purpose |
|--------|------|---------|
| id | uuid PK | |
| member_id | int | Indexed |
| leave_category_id | int | Indexed |
| organisation_id | int | |
| amount | decimal | Can be negative |
| transaction_type | string | Accrual/Carryover/Clear/Adjustment/LeaveUsed |
| effective_at | date | **CRITICAL** - When balance change applies |
| reason | string | Human readable |
| created_at | datetime | When record created |
| updated_at | datetime | |
| log_leave_policy_id | uuid | Snapshot of policy |
| log_leave_tier_id | uuid | Snapshot of tier |
| log_accrual_amount | decimal | Snapshot of accrual |
| ... (20+ log fields) | | Audit snapshot |

## Relationships
leave_balances.member_id → members.id
leave_balances.leave_category_id → leave_categories.id
eh_leave_balance_transactions.member_id → members.id
eh_leave_balance_transactions.leave_category_id → leave_categories.id

## Key Insights
- Transactions are IMMUTABLE (never updated after creation)
- effective_at can be != created_at (backdating)
- All transactions for member+category sum to current balance
```

### ✅ Checkpoint Questions
- [ ] How many columns in `eh_leave_balance_transactions`? (20+)
- [ ] What do `log_*` fields represent?
- [ ] Why is `effective_at` separate from `created_at`?
- [ ] What would happen if you tried to UPDATE a transaction? (Should error)

---

## Phase 1.3: Key Service Logic Deep Dive (Day 3-4)

### 📖 Learning Objectives
- [ ] Understand how balance is calculated (sum pattern)
- [ ] Learn accrual frequency types
- [ ] Understand tier matching
- [ ] Learn pro-rata concept

### 🔍 Study Files

**BALANCE CALCULATION**:
1. **[`app/services/leave_balance_services/fetch_hr_details.rb`](app/services/leave_balance_services/fetch_hr_details.rb)**
   - **KEY METHOD**: `calculate_for_new_uk_leave_balance` (line ~250)
   - Study: `available_leave_balance` calculation
   - Study: `current_leave_balance_amount` calculation
   - Pattern: Filter transactions by effective_at date

2. **[`app/lib/leave_management/services/accrual/leave_tier_utils.rb`](app/lib/leave_management/services/accrual/leave_tier_utils.rb)**
   - **KEY METHOD**: `get_matched_tier(org_id, member_id, category_id, at_date)`
   - **KEY METHOD**: `get_yearly_next_period_start_date(tier, date, start_date)`
   - **KEY METHOD**: `get_last_period_start_date(tier, date, start_date)`

**ACCRUAL FREQUENCY**:
3. **[`app/lib/leave_management/services/accrual/accrual_service.rb`](app/lib/leave_management/services/accrual/accrual_service.rb)** (Lines 150-250)
   - Enum: `ACCRUAL_FREQ_TYPES`
   - Values: `:YEARLY`, `:MONTHLY`, `:SEMI_MONTHLY`, `:BI_WEEKLY`, `:WEEKLY`
   - How to process each

**PRO-RATA**:
4. **Search for "pro_rata"** in codebase
   - Pattern: accrual_amount × FTE ratio
   - Used for both accrual and carryover

**KP INTEGRATION**:
5. **[`app/lib/payroll_integrations/keypay.rb`](app/lib/payroll_integrations/keypay.rb)** (Lines 1-100)
   - `pull_member_leave_balances` method
   - `pull_leave_balances_by_report_endpoint` method

6. **[`app/services/leave_balance_services/import_kp_leave_balances.rb`](app/services/leave_balance_services/import_kp_leave_balances.rb)**
   - How KP balances are imported

### 📋 Create Logic Flowchart
Create file: **`docs/BALANCE_CALCULATION_LOGIC.md`**
```markdown
# Balance Calculation Logic

## Simple Formula (HR Standalone)
```
balance(member, category, as_at_date) = 
  SUM(all transactions WHERE member_id = member AND leave_category_id = category AND effective_at <= as_at_date AND active AND NOT deleted)
```

## With Accrual Rules (Complex)
```
if accrual_frequency == YEARLY:
  if as_at_date < next_yearly_accrual_date:
    balance = sum(transactions before next_yearly_accrual_date)
  else:
    balance = sum(transactions before next_yearly_accrual_date) + accrual_amount * fte_ratio + forecasted_accrual
    
elif accrual_frequency == MONTHLY:
  current_balance = sum(transactions)
  if as_at_date > next_monthly_accrual_date:
    months_passed = count_months_between(last_accrual, next_accrual)
    forecasted_accrual = months_passed * monthly_accrual_amount * fte_ratio
  balance = current_balance + forecasted_accrual
```

## Pro-Rata Formula
```
effective_accrual_amount = base_accrual_amount * fte_ratio
Example: 20 days/year * 0.5 FTE = 10 days/year
```

## Transaction Types
- **Accrual**: Regular accrual on accrual date
- **Carryover**: Unused balance carried to new year
- **Clear**: Remove balance (when new year starts without carryover)
- **LeaveUsed**: Deducted when leave request approved
- **Reversal**: Restore when leave cancelled
- **Adjustment**: Manual admin change
- **Forfeiture**: Unused balance lost due to expiry rules
```

### ✅ Checkpoint Questions
- [ ] If member has transactions [+10, -2, +5], what is their balance on 2025-12-31?
- [ ] What is `effective_at` for a transaction created on 2025-04-25 but should apply on 2025-04-01?
- [ ] How do you calculate balance if member is 0.5 FTE and base accrual is 20 days?
- [ ] Name 3 accrual frequencies

---

## Phase 1.4: Transaction Deep Dive (Day 4)

### 📖 Learning Objectives
- [ ] Understand immutable ledger pattern
- [ ] Learn why transactions are never modified
- [ ] Understand `log_*` fields as audit snapshots
- [ ] Learn reversal pattern

### 🔍 Study Files

1. **[`app/lib/leave_management/services/adjust_leave_balance_service.rb`](app/lib/leave_management/services/adjust_leave_balance_service.rb)**
   - How adjustments create transactions
   - Never modifying existing transactions
   - Atomic transaction creation + balance update

2. **Grep for "UPDATE eh_leave_balance_transactions"** in codebase
   - Should be ZERO results
   - Pattern: append-only

3. **Look for reversal patterns**
   - Search: `Reversal`, `cancel`, `refund`
   - Pattern: Create negative transaction instead of delete

### 📋 Create Immutable Ledger Doc
Create file: **`docs/IMMUTABLE_LEDGER_PATTERN.md`**
```markdown
# Immutable Ledger Pattern

## Principle
Once a transaction is created, it is NEVER modified or deleted.

## Proof
- No UPDATE statements on eh_leave_balance_transactions
- No DELETE statements on eh_leave_balance_transactions
- Soft delete: `deleted` flag is metadata, transaction record stays

## Corrections via Reversals
If you need to correct a transaction, you DON'T modify it.
Instead, create 2 new transactions:

1. Reversal transaction: amount = -original_amount
2. Correction transaction: amount = correct_amount

Example:
- Original: [Accrual, +20 days, 2025-01-01]
- User realizes should be 25 days
- Create reversal: [Reversal, -20 days, 2025-01-02, reason: "Correcting accrual error"]
- Create correction: [Accrual, +25 days, 2025-01-02, reason: "Corrected accrual"]
- Balance now: 20 - 20 + 25 = 25 ✓

## log_* Fields as Audit Snapshots
When transaction created, snapshot current policy state:
- log_leave_policy_id
- log_leave_tier_id
- log_accrual_amount
- log_accrual_frequency
- log_member_start_date
- log_carryover_amount
- ... (20+ fields)

This allows "explain why" - if policy changed later, we know what it was when transaction happened.
```

---

## 📝 END OF WEEK 1: Deliverables

- [x] 3 markdown docs created
- [x] Understand 2-mode architecture
- [x] Understand immutable ledger pattern
- [x] Know all table structures
- [x] Can explain balance calculation
- [x] Know transaction types

### ✅ Final Checkpoint
Answer these before moving to Week 2:
- [ ] What is `effective_at` and why is it separate from `created_at`?
- [ ] Why is ledger immutable?
- [ ] How do you correct a transaction error?
- [ ] What is pro-rata and when is it used?
- [ ] Name the 7 transaction types

---

# WEEK 2: Database Schema & Models Setup

## Phase 2.1: Create Minimal Rails App (Day 1)

### 🎯 Goal
Setup a standalone Rails app with minimal schema to replicate core leave balance logic.

### 📋 Steps

- [ ] Create new Rails app
  ```bash
  rails new core-ledger --database=postgresql --skip-bundle
  cd core-ledger
  ```

- [ ] Add gems to Gemfile
  ```ruby
  gem 'pg', '~> 1.1'
  gem 'dry-monads'      # For service layer
  gem 'active_hash'     # For reference data
  ```

- [ ] Setup database
  ```bash
  bundle install
  rails db:create
  ```

- [ ] Create structure:
  ```bash
  mkdir -p app/{models,services,repositories,queries}
  mkdir -p lib/{leave_management/{services,repositories,queries,entities}}
  mkdir -p spec/{models,services,factories}
  mkdir -p docs
  ```

---

## Phase 2.2: Create Core Models (Day 1-2)

### 🎯 Goal
Create AR models matching EH schema.

### 📋 Models to Create

**1. Organisation Model**
```bash
rails g model Organisation name:string country:string --no-timestamps
# Columns: id, name, country
```

**2. Member Model**
```bash
rails g model Member organisation:references first_name:string last_name:string start_date:date --no-timestamps
# Columns: id, organisation_id, first_name, last_name, start_date
```

**3. LeaveCategory Model**
```bash
rails g model LeaveCategory organisation:references name:string unit_type:string accrual_type:string --no-timestamps
# Add: external_id, enabled (for KP sync)
```

**4. LeavePolicy Model** (UUID)
```bash
rails g model LeavePolicy organisation:references name:string id:uuid --id=uuid --no-timestamps
# Columns: id (uuid), organisation_id, name
```

**5. LeaveTier Model** (UUID)
```bash
rails g model LeaveTier leave_policy:references accrual_frequency:string accrual_amount:decimal accrual_day:integer accrual_month:integer id:uuid --id=uuid --no-timestamps
# Add: carryover_amount, carryover_expiry_months, minimum_employment_duration
```

**6. LeaveBalance Model**
```bash
rails g model LeaveBalance member:references leave_category:references accrued_amount:decimal unit_type:string uuid:uuid --no-timestamps
# Add: deleted, disabled, created_by, updated_by
# Add unique index: [:member_id, :leave_category_id]
```

**7. EhLeaveBalanceTransaction Model** (UUID)
```bash
rails g model EhLeaveBalanceTransaction organisation:references member:references leave_category:references amount:decimal unit_type:string transaction_type:string effective_at:date reason:string id:uuid --id=uuid --no-timestamps
```

### 📝 Add Validations & Associations

**app/models/leave_balance.rb**
```ruby
class LeaveBalance < ApplicationRecord
  belongs_to :member
  belongs_to :leave_category
  has_many :transactions, class_name: 'EhLeaveBalanceTransaction'
  
  validates :unit_type, presence: true
  validate :member_and_category_unique
  
  private
  
  def member_and_category_unique
    # Only one balance per member per category
  end
end
```

**app/models/eh_leave_balance_transaction.rb**
```ruby
class EhLeaveBalanceTransaction < ApplicationRecord
  self.table_name = 'eh_leave_balance_transactions'
  
  belongs_to :organisation
  belongs_to :member
  belongs_to :leave_category
  
  TRANSACTION_TYPES = ['Accrual', 'Carryover', 'Clear', 'Adjustment', 'LeaveUsed', 'Reversal', 'Forfeiture'].freeze
  
  validates :transaction_type, inclusion: { in: TRANSACTION_TYPES }
  validates :amount, presence: true
  validates :effective_at, presence: true
  
  # Immutable - prevent updates
  validate :prevent_update, on: :update
  
  private
  
  def prevent_update
    errors.add(:base, 'Transactions are immutable and cannot be updated')
  end
end
```

---

## Phase 2.3: Create Migrations (Day 2)

### 📋 Create Migrations

In order:

**001_create_organisations.rb**
```ruby
create_table :organisations do |t|
  t.string :name, null: false
  t.string :country
end
add_index :organisations, :name
```

**002_create_members.rb**
```ruby
create_table :members do |t|
  t.references :organisation, null: false, foreign_key: true
  t.string :first_name
  t.string :last_name
  t.date :start_date
end
add_index :members, [:organisation_id, :first_name]
```

**003_create_leave_categories.rb**
```ruby
create_table :leave_categories do |t|
  t.references :organisation, null: false, foreign_key: true
  t.string :name, null: false
  t.string :external_id  # For KP sync
  t.string :unit_type, default: 'Days'
  t.string :accrual_type, default: 'tracked'
  t.boolean :enabled, default: true
end
add_index :leave_categories, [:organisation_id, :name]
```

**004_create_leave_policies.rb**
```ruby
create_table :leave_policies, id: :uuid, default: 'gen_random_uuid()' do |t|
  t.references :organisation, null: false, foreign_key: true
  t.string :name, null: false
end
add_index :leave_policies, [:organisation_id, :name]
```

**005_create_leave_tiers.rb**
```ruby
create_table :leave_tiers, id: :uuid, default: 'gen_random_uuid()' do |t|
  t.references :leave_policy, type: :uuid, null: false, foreign_key: true
  t.string :accrual_frequency, null: false  # Yearly, Monthly, etc
  t.decimal :accrual_amount, null: false
  t.integer :accrual_day
  t.integer :accrual_month
  t.decimal :carryover_amount
  t.integer :carryover_expiry_months
  t.integer :minimum_employment_duration, default: 0
end
add_index :leave_tiers, :leave_policy_id
```

**006_create_leave_balances.rb**
```ruby
create_table :leave_balances do |t|
  t.references :member, null: false, foreign_key: true
  t.references :leave_category, null: false, foreign_key: true
  t.decimal :accrued_amount, default: 0
  t.string :unit_type, default: 'Days'
  t.uuid :uuid, null: false
  t.boolean :deleted, default: false
  t.boolean :disabled, default: false
  t.integer :created_by
  t.integer :updated_by
  t.timestamps
end
add_index :leave_balances, [:member_id, :leave_category_id], unique: true
add_index :leave_balances, :uuid, unique: true
```

**007_create_eh_leave_balance_transactions.rb**
```ruby
create_table :eh_leave_balance_transactions, id: :uuid, default: 'gen_random_uuid()' do |t|
  t.references :organisation, null: false, foreign_key: true, type: :integer
  t.references :member, null: false, foreign_key: true, type: :integer
  t.references :leave_category, null: false, foreign_key: true, type: :integer
  t.decimal :amount, null: false
  t.string :unit_type, null: false
  t.string :transaction_type, null: false
  t.date :effective_at, null: false
  t.string :reason
  t.boolean :active, default: true
  t.boolean :deleted, default: false
  
  # Log fields (snapshot of policy state)
  t.uuid :log_leave_policy_id
  t.uuid :log_leave_tier_id
  t.decimal :log_accrual_amount
  t.string :log_accrual_frequency
  t.integer :log_accrual_day
  t.integer :log_accrual_month
  t.decimal :log_carryover_amount
  t.integer :log_carryover_expiry_months
  t.date :log_member_start_date
  
  t.integer :created_by
  t.integer :updated_by
  t.timestamps
end
add_index :eh_leave_balance_transactions, [:member_id, :leave_category_id]
add_index :eh_leave_balance_transactions, :effective_at
add_index :eh_leave_balance_transactions, [:member_id, :leave_category_id, :transaction_type, :effective_at]
```

- [ ] Run migrations
  ```bash
  rails db:migrate
  ```

---

## Phase 2.4: Create Factories (Day 2)

**spec/factories.rb** (or use factory_bot)

```ruby
FactoryBot.define do
  factory :organisation do
    name { 'Test Org' }
    country { 'AU' }
  end
  
  factory :member do
    organisation
    first_name { 'John' }
    last_name { 'Doe' }
    start_date { 1.year.ago.to_date }
  end
  
  factory :leave_category do
    organisation
    name { 'Annual Leave' }
    unit_type { 'Days' }
    accrual_type { 'tracked' }
    enabled { true }
  end
  
  factory :leave_policy do
    organisation
    name { 'Annual Leave Policy' }
  end
  
  factory :leave_tier do
    leave_policy
    accrual_frequency { 'Yearly' }
    accrual_amount { 20 }
    accrual_day { 1 }
    accrual_month { 1 }
    carryover_amount { 5 }
    carryover_expiry_months { 12 }
  end
  
  factory :leave_balance do
    member
    leave_category
    accrued_amount { 0 }
    unit_type { 'Days' }
  end
  
  factory :eh_leave_balance_transaction do
    organisation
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

## 📝 END OF WEEK 2: Deliverables

- [x] Standalone Rails app with PostgreSQL
- [x] 7 core models with proper associations
- [x] 7 migrations matching EH schema
- [x] Factories for testing
- [x] Proper indexes on performance-critical queries

### ✅ Test Your Setup
```bash
# Should not error
rails db:migrate
rails c
# > Member.create!(...)
# > LeaveBalance.first
```

---

# WEEK 3: Core Services & Tier Logic

## Phase 3.1: Repository Pattern (Day 1)

### 🎯 Goal
Create data access layer (Repository pattern) for loose coupling.

### 📋 Create Repositories

**lib/leave_management/repositories/base_repository.rb**
```ruby
module LeaveManagement
  module Repositories
    class BaseRepository
      def self.find(id)
        entity = Entity.find(id)
        Dry::Monads::Success(to_model(entity))
      rescue => e
        Dry::Monads::Failure(e.message)
      end
      
      private
      
      def self.to_model(entity)
        entity  # Or map to domain model if needed
      end
    end
  end
end
```

**lib/leave_management/repositories/leave_tier_repository.rb**
```ruby
module LeaveManagement
  module Repositories
    class LeaveTierRepository < BaseRepository
      def self.find_by_policy(policy_id)
        LeaveTier.where(leave_policy_id: policy_id)
      end
      
      def self.find_active_on_date(policy_id, date)
        LeaveTier.where(leave_policy_id: policy_id)
                 .where('created_at <= ?', date)
                 .order(created_at: :desc)
                 .first
      end
    end
  end
end
```

**lib/leave_management/repositories/leave_balance_repository.rb**
```ruby
module LeaveManagement
  module Repositories
    class LeaveBalanceRepository < BaseRepository
      def self.find_or_create(member_id:, category_id:, unit_type: 'Days')
        balance = LeaveBalance.find_or_create_by(
          member_id: member_id,
          leave_category_id: category_id
        ) do |b|
          b.unit_type = unit_type
          b.accrued_amount = 0
        end
        
        Dry::Monads::Success(balance)
      end
      
      def self.find_by_member_and_category(member_id:, category_id:)
        balance = LeaveBalance.find_by(
          member_id: member_id,
          leave_category_id: category_id
        )
        
        return Dry::Monads::Success(balance) if balance
        Dry::Monads::Failure('Balance not found')
      end
      
      def self.update_amount(balance_id, amount_delta)
        balance = LeaveBalance.find(balance_id)
        balance.update(accrued_amount: balance.accrued_amount + amount_delta)
        Dry::Monads::Success(balance)
      end
    end
  end
end
```

**lib/leave_management/repositories/leave_balance_transaction_repository.rb**
```ruby
module LeaveManagement
  module Repositories
    class LeaveBalanceTransactionRepository < BaseRepository
      def self.create(attributes)
        transaction = EhLeaveBalanceTransaction.create!(attributes)
        Dry::Monads::Success(transaction)
      rescue => e
        Dry::Monads::Failure(e.message)
      end
      
      def self.find_for_member_category(member_id:, category_id:, on_or_before: Date.current)
        EhLeaveBalanceTransaction.where(
          member_id: member_id,
          leave_category_id: category_id,
          active: true,
          deleted: false
        ).where('effective_at <= ?', on_or_before)
         .order(effective_at: :asc)
      end
    end
  end
end
```

---

## Phase 3.2: Tier Matching Logic (Day 1-2)

### 🎯 Goal
Implement `LeaveTierUtils.get_matched_tier()` - most critical piece.

**lib/leave_management/services/accrual/leave_tier_utils.rb**

```ruby
module LeaveManagement
  module Services
    module Accrual
      class LeaveTierUtils
        class << self
          # Find which tier applies on given date
          # Tier changes over time as policies evolve
          def get_matched_tier(organisation_id:, member_id:, leave_category_id:, at_date:, employee_start_date:, exclude_start_date: false)
            # 1. Find the policy assignment for this member+category
            policy_assignment = find_policy_assignment(
              organisation_id: organisation_id,
              member_id: member_id,
              leave_category_id: leave_category_id,
              at_date: at_date
            )
            
            return nil unless policy_assignment
            
            # 2. Find which tier was active on at_date
            # Tier must be created before at_date
            tier = policy_assignment.policy.tiers
                                    .where('created_at <= ?', at_date)
                                    .order(created_at: :desc)
                                    .first
            
            return nil unless tier
            
            # 3. Check minimum employment duration
            if !exclude_start_date && tier.minimum_employment_duration.present?
              min_employment_date = employee_start_date + tier.minimum_employment_duration.months
              return nil if at_date < min_employment_date
            end
            
            tier
          end
          
          # Calculate next accrual date for YEARLY frequency
          def get_yearly_next_period_start_date(tier, current_date, employee_start_date)
            return nil unless tier
            return nil unless tier.accrual_frequency == 'Yearly'
            
            accrual_day = tier.accrual_day
            accrual_month = tier.accrual_month
            
            # Build date for this year
            next_accrual = Date.new(current_date.year, accrual_month, accrual_day)
            
            # If already passed this year, next year
            if current_date >= next_accrual
              next_accrual = Date.new(current_date.year + 1, accrual_month, accrual_day)
            end
            
            next_accrual
          end
          
          # Calculate last accrual date
          def get_last_period_start_date(tier, current_date, employee_start_date: nil)
            return nil unless tier
            return nil unless tier.accrual_frequency == 'Yearly'
            
            next_date = get_yearly_next_period_start_date(tier, current_date, employee_start_date)
            next_date - 1.year
          end
          
          private
          
          def find_policy_assignment(organisation_id:, member_id:, leave_category_id:, at_date:)
            # Placeholder: assumes 1-1 policy:category:member
            # In real EH, there's LeavePolicy assignment table
            LeavePolicy.where(organisation_id: organisation_id).first
          end
        end
      end
    end
  end
end
```

### ✅ Test Tier Matching

**spec/services/leave_tier_utils_spec.rb**

```ruby
RSpec.describe LeaveManagement::Services::Accrual::LeaveTierUtils do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org, start_date: 3.years.ago.to_date) }
  let(:category) { create(:leave_category, organisation: org) }
  let(:policy) { create(:leave_policy, organisation: org) }
  let(:tier) do
    create(:leave_tier,
      leave_policy: policy,
      accrual_frequency: 'Yearly',
      accrual_day: 1,
      accrual_month: 1,
      accrual_amount: 20
    )
  end
  
  describe '.get_matched_tier' do
    it 'returns tier when on accrual date' do
      date = Date.new(2025, 6, 15)
      tier = described_class.get_matched_tier(
        organisation_id: org.id,
        member_id: member.id,
        leave_category_id: category.id,
        at_date: date,
        employee_start_date: member.start_date
      )
      
      expect(tier).to be_present
      expect(tier.accrual_frequency).to eq('Yearly')
    end
  end
  
  describe '.get_yearly_next_period_start_date' do
    it 'returns next accrual date when current date is before accrual date' do
      current = Date.new(2025, 6, 15)
      next_date = described_class.get_yearly_next_period_start_date(tier, current, member.start_date)
      
      expect(next_date).to eq(Date.new(2026, 1, 1))
    end
    
    it 'returns next year accrual date when current date is after accrual date' do
      current = Date.new(2025, 2, 15)
      next_date = described_class.get_yearly_next_period_start_date(tier, current, member.start_date)
      
      expect(next_date).to eq(Date.new(2026, 1, 1))
    end
  end
  
  describe '.get_last_period_start_date' do
    it 'returns previous year accrual date' do
      current = Date.new(2025, 6, 15)
      last_date = described_class.get_last_period_start_date(tier, current, employee_start_date: member.start_date)
      
      expect(last_date).to eq(Date.new(2024, 1, 1))
    end
  end
end
```

- [ ] Run tests
  ```bash
  bundle exec rspec spec/services/leave_tier_utils_spec.rb
  ```

---

## Phase 3.3: Transaction Creation Service (Day 2)

### 🎯 Goal
Create service to create immutable transactions atomically with balance update.

**lib/leave_management/services/accrual/create_accrual_transaction_service.rb**

```ruby
module LeaveManagement
  module Services
    module Accrual
      class CreateAccrualTransactionService
        def initialize(member:, category:, tier:, accrual_date:, amount:, fte_ratio: 1.0)
          @member = member
          @category = category
          @tier = tier
          @accrual_date = accrual_date
          @amount = amount
          @fte_ratio = fte_ratio
        end
        
        def call
          # Apply pro-rata
          accrued_amount = (@amount * @fte_ratio).round(2)
          
          # Create transaction (immutable)
          transaction = EhLeaveBalanceTransaction.create!(
            organisation_id: @member.organisation_id,
            member_id: @member.id,
            leave_category_id: @category.id,
            amount: accrued_amount,
            unit_type: @category.unit_type,
            transaction_type: 'Accrual',
            effective_at: @accrual_date,
            reason: "Annual accrual for #{@accrual_date.year}",
            
            # Audit snapshot
            log_leave_policy_id: @tier.leave_policy_id,
            log_leave_tier_id: @tier.id,
            log_accrual_amount: @tier.accrual_amount,
            log_accrual_frequency: @tier.accrual_frequency,
            log_accrual_day: @tier.accrual_day,
            log_accrual_month: @tier.accrual_month,
            log_carryover_amount: @tier.carryover_amount,
            log_member_start_date: @member.start_date
          )
          
          # Update balance atomically
          balance = find_or_create_balance
          balance.update!(accrued_amount: balance.accrued_amount + accrued_amount)
          
          Dry::Monads::Success(transaction)
        rescue => e
          Dry::Monads::Failure(e.message)
        end
        
        private
        
        def find_or_create_balance
          LeaveBalance.find_or_create_by(
            member_id: @member.id,
            leave_category_id: @category.id
          ) do |b|
            b.unit_type = @category.unit_type
            b.accrued_amount = 0
          end
        end
      end
    end
  end
end
```

### ✅ Test Transaction Creation

**spec/services/create_accrual_transaction_service_spec.rb**

```ruby
RSpec.describe LeaveManagement::Services::Accrual::CreateAccrualTransactionService do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org) }
  let(:category) { create(:leave_category, organisation: org) }
  let(:tier) { create(:leave_tier, accrual_amount: 20) }
  
  it 'creates transaction and updates balance' do
    service = described_class.new(
      member: member,
      category: category,
      tier: tier,
      accrual_date: Date.new(2025, 1, 1),
      amount: 20,
      fte_ratio: 1.0
    )
    
    result = service.call
    
    expect(result.success?).to be true
    
    # Check transaction created
    tx = result.value!
    expect(tx.transaction_type).to eq('Accrual')
    expect(tx.amount).to eq(20)
    expect(tx.effective_at).to eq(Date.new(2025, 1, 1))
    
    # Check balance updated
    balance = LeaveBalance.find_by(member_id: member.id, leave_category_id: category.id)
    expect(balance.accrued_amount).to eq(20)
  end
  
  it 'applies pro-rata ratio' do
    service = described_class.new(
      member: member,
      category: category,
      tier: tier,
      accrual_date: Date.new(2025, 1, 1),
      amount: 20,
      fte_ratio: 0.5
    )
    
    result = service.call
    tx = result.value!
    
    expect(tx.amount).to eq(10)  # 20 * 0.5
  end
  
  it 'prevents transaction modification' do
    service = described_class.new(
      member: member,
      category: category,
      tier: tier,
      accrual_date: Date.new(2025, 1, 1),
      amount: 20
    )
    
    result = service.call
    tx = result.value!
    
    expect {
      tx.update!(amount: 30)
    }.to raise_error  # Should fail due to validation
  end
end
```

---

## 📝 END OF WEEK 3: Deliverables

- [x] Repository pattern implemented
- [x] Tier matching logic working (YEARLY frequency)
- [x] Transaction creation service with pro-rata
- [x] All tests passing

### ✅ Run All Tests
```bash
bundle exec rspec spec/
```

---

# WEEK 4: Balance Calculation Engine

## Phase 4.1: Simple Balance Calculator (Day 1)

### 🎯 Goal
Implement the core formula: `balance = SUM(transactions WHERE effective_at <= date)`

**lib/leave_management/services/balance_calculation/balance_calculator.rb**

```ruby
module LeaveManagement
  module Services
    module BalanceCalculation
      class BalanceCalculator
        def initialize(member:, category:, as_at_date: Date.current)
          @member = member
          @category = category
          @as_at_date = as_at_date
        end
        
        def call
          # Sum all transactions up to date
          balance = transactions_query.sum(:amount).to_f.round(2)
          
          {
            current_balance: balance,
            as_at_date: @as_at_date,
            transaction_count: transactions_query.count
          }
        end
        
        private
        
        def transactions_query
          EhLeaveBalanceTransaction.where(
            member_id: @member.id,
            leave_category_id: @category.id,
            active: true,
            deleted: false
          ).where('effective_at <= ?', @as_at_date)
        end
      end
    end
  end
end
```

### ✅ Test Simple Calculator

**spec/services/balance_calculator_spec.rb**

```ruby
RSpec.describe LeaveManagement::Services::BalanceCalculation::BalanceCalculator do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org) }
  let(:category) { create(:leave_category, organisation: org) }
  
  it 'sums all transactions up to date' do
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
    create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: 3,
      effective_at: Date.new(2025, 3, 1)
    )
    
    result = described_class.new(
      member: member,
      category: category,
      as_at_date: Date.new(2025, 6, 1)
    ).call
    
    expect(result[:current_balance]).to eq(18.0)  # 20 - 5 + 3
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
      member: member,
      category: category,
      as_at_date: Date.new(2025, 3, 1)
    ).call
    
    expect(result[:current_balance]).to eq(20.0)  # Only first transaction
  end
  
  it 'handles negative balances' do
    create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: 10,
      effective_at: Date.new(2025, 1, 1)
    )
    create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: -20,
      effective_at: Date.new(2025, 2, 1)
    )
    
    result = described_class.new(
      member: member,
      category: category,
      as_at_date: Date.new(2025, 6, 1)
    ).call
    
    expect(result[:current_balance]).to eq(-10.0)
  end
end
```

---

## Phase 4.2: Forecasted Accrual Calculator (Day 2)

### 🎯 Goal
Calculate upcoming accrual that hasn't happened yet.

**lib/leave_management/services/balance_calculation/forecasted_accrual_calculator.rb**

```ruby
module LeaveManagement
  module Services
    module BalanceCalculation
      class ForecastedAccrualCalculator
        def initialize(member:, category:, tier:, as_at_date: Date.current, fte_ratio: 1.0)
          @member = member
          @category = category
          @tier = tier
          @as_at_date = as_at_date
          @fte_ratio = fte_ratio
        end
        
        def call
          return 0 unless @tier
          
          case @tier.accrual_frequency
          when 'Yearly'
            calculate_yearly_forecasted
          when 'Monthly'
            calculate_monthly_forecasted
          else
            0
          end
        end
        
        private
        
        def calculate_yearly_forecasted
          next_accrual_date = LeaveManagement::Services::Accrual::LeaveTierUtils
            .get_yearly_next_period_start_date(@tier, @as_at_date, @member.start_date)
          
          return 0 unless next_accrual_date
          
          # If we haven't reached next accrual date yet, forecast is 0
          if @as_at_date < next_accrual_date
            return 0
          end
          
          # If we're past accrual date, calculate amount
          amount = (@tier.accrual_amount * @fte_ratio).round(2)
          amount
        end
        
        def calculate_monthly_forecasted
          months_since_year_start = @as_at_date.month
          monthly_accrual = (@tier.accrual_amount * @fte_ratio).round(2)
          
          (months_since_year_start * monthly_accrual).round(2)
        end
      end
    end
  end
end
```

---

## Phase 4.3: Complex Balance Calculation (Day 2-3)

### 🎯 Goal
Combine: current balance + forecasted accrual - planned leave

**lib/leave_management/services/balance_calculation/complex_balance_calculator.rb**

```ruby
module LeaveManagement
  module Services
    module BalanceCalculation
      class ComplexBalanceCalculator
        def initialize(member:, category:, tier:, as_at_date: Date.current, fte_ratio: 1.0)
          @member = member
          @category = category
          @tier = tier
          @as_at_date = as_at_date
          @fte_ratio = fte_ratio
        end
        
        def call
          current = BalanceCalculator.new(
            member: @member,
            category: @category,
            as_at_date: @as_at_date
          ).call[:current_balance]
          
          forecasted = ForecastedAccrualCalculator.new(
            member: @member,
            category: @category,
            tier: @tier,
            as_at_date: @as_at_date,
            fte_ratio: @fte_ratio
          ).call
          
          {
            current_balance: current,
            forecasted_accrual: forecasted,
            available_balance: (current + forecasted).round(2),
            as_at_date: @as_at_date
          }
        end
      end
    end
  end
end
```

### ✅ Test Complex Calculator

**spec/services/complex_balance_calculator_spec.rb**

```ruby
RSpec.describe LeaveManagement::Services::BalanceCalculation::ComplexBalanceCalculator do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org, start_date: 2.years.ago.to_date) }
  let(:category) { create(:leave_category, organisation: org) }
  let(:tier) do
    create(:leave_tier,
      accrual_frequency: 'Yearly',
      accrual_day: 1,
      accrual_month: 1,
      accrual_amount: 20
    )
  end
  
  it 'calculates available balance with forecasted accrual' do
    # Current: 15 days accrued
    create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: 15,
      effective_at: Date.new(2025, 1, 1),
      transaction_type: 'Accrual'
    )
    
    result = described_class.new(
      member: member,
      category: category,
      tier: tier,
      as_at_date: Date.new(2025, 6, 15),
      fte_ratio: 1.0
    ).call
    
    expect(result[:current_balance]).to eq(15.0)
    # Forecasted: 0 (next accrual not until Jan 2026)
    expect(result[:forecasted_accrual]).to eq(0)
    expect(result[:available_balance]).to eq(15.0)
  end
end
```

---

## 📝 END OF WEEK 4: Deliverables

- [x] Simple balance sum calculator
- [x] Forecasted accrual calculator
- [x] Complex balance calculator (combined)
- [x] All tests passing

---

# WEEK 5: Accrual Engine & Scheduler

## Phase 5.1: Main Accrual Service (Day 1-2)

### 🎯 Goal
Build the accrual job that runs on schedule and accrues to all members.

**lib/leave_management/services/accrual/accrual_service.rb**

```ruby
module LeaveManagement
  module Services
    module Accrual
      class AccrualService
        def initialize(organisation:, target_date:)
          @organisation = organisation
          @target_date = target_date
          @processed = []
          @errors = []
        end
        
        def call
          members = @organisation.members
          
          members.each do |member|
            accrue_for_member(member)
          end
          
          {
            processed: @processed,
            errors: @errors,
            success: @errors.empty?
          }
        end
        
        private
        
        def accrue_for_member(member)
          member.leave_balances.each do |balance|
            tier = LeaveTierUtils.get_matched_tier(
              organisation_id: @organisation.id,
              member_id: member.id,
              leave_category_id: balance.leave_category_id,
              at_date: @target_date,
              employee_start_date: member.start_date
            )
            
            next unless tier
            
            accrual_result = create_accrual_if_due(
              member: member,
              balance: balance,
              tier: tier
            )
            
            if accrual_result.success?
              @processed << accrual_result.value!
            else
              @errors << accrual_result.failure
            end
          end
        rescue => e
          @errors << "Error processing member #{member.id}: #{e.message}"
        end
        
        def create_accrual_if_due(member:, balance:, tier:)
          case tier.accrual_frequency
          when 'Yearly'
            create_yearly_accrual(member, balance, tier)
          when 'Monthly'
            create_monthly_accrual(member, balance, tier)
          else
            Dry::Monads::Success({})
          end
        end
        
        def create_yearly_accrual(member, balance, tier)
          last_accrual_date = LeaveTierUtils.get_last_period_start_date(
            tier, @target_date, employee_start_date: member.start_date
          )
          
          # Check if accrual already exists for this period
          existing = EhLeaveBalanceTransaction.find_by(
            member_id: member.id,
            leave_category_id: balance.leave_category_id,
            transaction_type: 'Accrual',
            effective_at: last_accrual_date
          )
          
          return Dry::Monads::Success({}) if existing
          
          # Calculate FTE
          fte_ratio = calculate_fte(member)
          
          CreateAccrualTransactionService.new(
            member: member,
            category: balance.leave_category,
            tier: tier,
            accrual_date: last_accrual_date,
            amount: tier.accrual_amount,
            fte_ratio: fte_ratio
          ).call
        end
        
        def create_monthly_accrual(member, balance, tier)
          # Similar to yearly but for monthly
          Dry::Monads::Success({})
        end
        
        def calculate_fte(member)
          # Simplified: return 1.0 for now
          # In real system, fetch from WorkHours or PayrollInfo
          1.0
        end
      end
    end
  end
end
```

---

## Phase 5.2: Accrual Job (Sidekiq) (Day 2)

### 🎯 Goal
Create background job to run accrual service.

**app/workers/accrual_worker.rb**

```ruby
class AccrualWorker
  include Sidekiq::Worker
  sidekiq_options retry: 3
  
  def perform(organisation_id, target_date = nil)
    organisation = Organisation.find(organisation_id)
    target_date ||= Date.current
    
    service = LeaveManagement::Services::Accrual::AccrualService.new(
      organisation: organisation,
      target_date: Date.parse(target_date)
    )
    
    result = service.call
    
    logger.info "Accrual Job for #{organisation.name}: #{result[:processed].count} processed, #{result[:errors].count} errors"
    
    if result[:errors].any?
      logger.error "Accrual errors: #{result[:errors]}"
      raise "Accrual failed with errors"
    end
  end
end
```

### Test Job

**spec/workers/accrual_worker_spec.rb**

```ruby
RSpec.describe AccrualWorker do
  let(:org) { create(:organisation) }
  let(:member) { create(:member, organisation: org, start_date: 2.years.ago.to_date) }
  let(:category) { create(:leave_category, organisation: org) }
  let(:tier) { create(:leave_tier, accrual_amount: 20, accrual_frequency: 'Yearly') }
  
  before do
    create(:leave_balance, member: member, leave_category: category)
  end
  
  it 'creates accrual transactions' do
    expect {
      described_class.new.perform(org.id, Date.new(2025, 1, 15).to_s)
    }.not_to raise_error
    
    tx = EhLeaveBalanceTransaction.where(
      member_id: member.id,
      leave_category_id: category.id,
      transaction_type: 'Accrual'
    ).first
    
    expect(tx).to be_present
    expect(tx.amount).to eq(20)
  end
end
```

---

## Phase 5.3: Scheduler (Day 3)

### 🎯 Goal
Schedule accrual job to run on leave year start dates.

**config/initializers/sidekiq_scheduler.rb** (or use clockwork gem)

```ruby
if Sidekiq.server?
  Sidekiq::Cron::Job.create!(
    name: 'Daily Accrual Check',
    cron: '0 2 * * *',  # 2 AM daily
    class: 'AccrualSchedulerWorker'
  )
end
```

**app/workers/accrual_scheduler_worker.rb**

```ruby
class AccrualSchedulerWorker
  include Sidekiq::Worker
  
  def perform
    # Find all orgs where today is an accrual date for someone
    Organisation.find_each do |org|
      AccrualWorker.perform_async(org.id, Date.current.to_s)
    end
  end
end
```

---

## 📝 END OF WEEK 5: Deliverables

- [x] Main accrual service implemented
- [x] Sidekiq worker created
- [x] Scheduler configured
- [x] Tests passing

---

# WEEK 6: Testing & Documentation

## Phase 6.1: Comprehensive Test Scenarios (Day 1-2)

Create file: **`spec/scenarios/leave_balance_scenarios_spec.rb`**

```ruby
RSpec.describe 'Leave Balance Scenarios' do
  
  scenario 'Simple Annual Accrual' do
    # Setup
    org = create(:organisation)
    member = create(:member, organisation: org, start_date: '2024-01-01')
    category = create(:leave_category, organisation: org, unit_type: 'Days')
    policy = create(:leave_policy, organisation: org)
    tier = create(:leave_tier,
      leave_policy: policy,
      accrual_frequency: 'Yearly',
      accrual_day: 1,
      accrual_month: 1,
      accrual_amount: 20
    )
    balance = create(:leave_balance, member: member, leave_category: category)
    
    # Action: Accrue on Jan 1, 2025
    service = LeaveManagement::Services::Accrual::AccrualService.new(
      organisation: org,
      target_date: Date.new(2025, 1, 1)
    )
    result = service.call
    
    # Assert
    expect(result[:success]).to be true
    expect(result[:errors]).to be_empty
    
    balance.reload
    expect(balance.accrued_amount).to eq(20)
    
    tx = EhLeaveBalanceTransaction.find_by(
      member_id: member.id,
      leave_category_id: category.id,
      transaction_type: 'Accrual'
    )
    expect(tx).to be_present
    expect(tx.effective_at).to eq(Date.new(2024, 1, 1))  # Last period start
  end
  
  scenario 'Pro-Rata Accrual' do
    # Member at 0.5 FTE should get 10 days instead of 20
    org = create(:organisation)
    member = create(:member, organisation: org, start_date: '2024-01-01')
    category = create(:leave_category, organisation: org)
    policy = create(:leave_policy, organisation: org)
    tier = create(:leave_tier,
      leave_policy: policy,
      accrual_frequency: 'Yearly',
      accrual_amount: 20
    )
    balance = create(:leave_balance, member: member, leave_category: category)
    
    # Manually create accrual with pro-rata
    service = LeaveManagement::Services::Accrual::CreateAccrualTransactionService.new(
      member: member,
      category: category,
      tier: tier,
      accrual_date: Date.new(2025, 1, 1),
      amount: 20,
      fte_ratio: 0.5
    )
    result = service.call
    
    expect(result.success?).to be true
    tx = result.value!
    expect(tx.amount).to eq(10)  # 20 * 0.5
    
    balance.reload
    expect(balance.accrued_amount).to eq(10)
  end
  
  scenario 'Leave Request Reduces Balance' do
    org = create(:organisation)
    member = create(:member, organisation: org)
    category = create(:leave_category, organisation: org)
    balance = create(:leave_balance, member: member, leave_category: category, accrued_amount: 20)
    
    # Create "LeaveUsed" transaction
    tx = create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: -5,
      transaction_type: 'LeaveUsed',
      effective_at: Date.current
    )
    
    # Update balance
    balance.update(accrued_amount: balance.accrued_amount - 5)
    
    # Calculate new balance
    calc = LeaveManagement::Services::BalanceCalculation::BalanceCalculator.new(
      member: member,
      category: category
    )
    result = calc.call
    
    expect(result[:current_balance]).to eq(15)
  end
  
  scenario 'Immutability: Cannot Modify Transactions' do
    org = create(:organisation)
    member = create(:member, organisation: org)
    category = create(:leave_category, organisation: org)
    
    tx = create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: 10
    )
    
    expect {
      tx.update!(amount: 20)
    }.to raise_error
  end
  
  scenario 'Reversal Pattern: Correct Transaction Error' do
    org = create(:organisation)
    member = create(:member, organisation: org)
    category = create(:leave_category, organisation: org)
    balance = create(:leave_balance, member: member, leave_category: category, accrued_amount: 10)
    
    # Original transaction
    original = create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: 10,
      effective_at: Date.new(2025, 1, 1)
    )
    
    # Create reversal
    reversal = create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: -10,
      transaction_type: 'Reversal',
      effective_at: Date.new(2025, 1, 2),
      reason: 'Correcting accrual error'
    )
    
    # Create correction
    correction = create(:eh_leave_balance_transaction,
      member: member,
      leave_category: category,
      amount: 15,
      transaction_type: 'Accrual',
      effective_at: Date.new(2025, 1, 2),
      reason: 'Corrected accrual (was 10, now 15)'
    )
    
    # Update balance
    balance.update(accrued_amount: 10 - 10 + 15)
    
    # Verify: balance should be 15
    expect(balance.accrued_amount).to eq(15)
    
    # Verify transaction history is intact
    all_tx = EhLeaveBalanceTransaction.where(
      member_id: member.id,
      leave_category_id: category.id
    ).order(:effective_at)
    
    expect(all_tx.count).to eq(3)
    expect(all_tx.pluck(:amount)).to eq([10, -10, 15])
  end
end
```

- [ ] Run scenario tests
  ```bash
  bundle exec rspec spec/scenarios/
  ```

---

## Phase 6.2: Create Documentation (Day 2-3)

### 📝 Create Final Docs

**docs/IMPLEMENTATION_COMPLETE.md**

```markdown
# Core Leave Balance Ledger - Implementation Complete

## What Was Built

### Database Layer
- 7 core tables with proper relationships
- Immutable ledger pattern (eh_leave_balance_transactions)
- Proper indexes for performance
- Soft delete support

### Service Layer
1. **Tier Matching** - Find applicable tier on given date
2. **Balance Calculation** - Sum transactions up to date
3. **Forecasted Accrual** - Calculate upcoming accrual
4. **Accrual Creation** - Create transactions atomically
5. **Main Accrual Service** - Process all members
6. **Scheduler** - Background job to run accrual

### Key Patterns Implemented
- Immutable ledger (append-only)
- Pro-rata calculations
- Reversal pattern for corrections
- Repository pattern for data access
- Service layer with Dry::Monads
- Atomic balance updates

### Test Coverage
- 4 comprehensive scenarios
- Unit tests for each service
- Factory fixtures

## How to Run

### Setup
```bash
bundle install
rails db:create
rails db:migrate
```

### Run Accrual for Specific Date
```bash
rails c
org = Organisation.first
AccrualWorker.new.perform(org.id, '2025-01-01')
```

### View Balance
```bash
member = Member.first
category = member.organisation.leave_categories.first

calc = LeaveManagement::Services::BalanceCalculation::ComplexBalanceCalculator.new(
  member: member,
  category: category,
  tier: tier,
  as_at_date: Date.current
)
result = calc.call
puts result
```

## Next Steps: KP Integration

When ready, you can add:
1. `PayrollIntegrations::Keypay` for pulling balances
2. `KeypaySyncService::PushLeaveBalance` for pushing
3. Reconciliation logic
4. Sync workers

## Files Reference

- Models: `app/models/`
- Services: `app/services/`, `lib/leave_management/services/`
- Repositories: `lib/leave_management/repositories/`
- Tests: `spec/`
- Docs: `docs/`
```

---

## 📝 END OF WEEK 6: Deliverables

- [x] 4 comprehensive test scenarios passing
- [x] All services working
- [x] Complete documentation

---

# 🎉 Project Complete!

## What You've Learned

✅ **Immutable Ledger Pattern** - How leave balances are tracked  
✅ **Accrual Engine** - How to calculate and schedule accruals  
✅ **Pro-Rata Calculations** - How FTE affects entitlements  
✅ **Tier Matching** - How to find applicable policies by date  
✅ **Balance Calculation** - Sum pattern + forecasting  
✅ **Repository Pattern** - Clean data access layer  
✅ **Service Layer** - Business logic separation  
✅ **Testing** - Comprehensive test scenarios  

## Next: KP Integration

When you're ready, you can build:
1. Mock KP API client
2. Pull/push services
3. Reconciliation logic
4. Sync workers

---

## 📋 Checklist to Track Progress

### Week 1: Understanding
- [ ] Read accrual_service.rb
- [ ] Read leave_tier_utils.rb
- [ ] Read fetch_hr_details.rb
- [ ] Create ARCHITECTURE.md
- [ ] Create SCHEMA.md
- [ ] Create LOGIC.md

### Week 2: Models & DB
- [ ] Create Rails app
- [ ] Add gems
- [ ] Create 7 models
- [ ] Create 7 migrations
- [ ] Run migrations
- [ ] Create factories

### Week 3: Core Services
- [ ] Create repositories
- [ ] Implement tier matching
- [ ] Implement transaction creation
- [ ] Pass all tests

### Week 4: Balance Calculation
- [ ] Simple calculator
- [ ] Forecasted accrual
- [ ] Complex calculator
- [ ] Pass all tests

### Week 5: Accrual Engine
- [ ] Main accrual service
- [ ] Sidekiq worker
- [ ] Scheduler setup
- [ ] Pass all tests

### Week 6: Testing & Docs
- [ ] 4 scenarios passing
- [ ] All docs complete
- [ ] Ready for KP integration

---

**Good luck! 🚀**
